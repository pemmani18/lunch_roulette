alter table public.lunch_votes
  add column vote_id uuid not null default gen_random_uuid(),
  alter column restaurant_id drop not null;

alter table public.lunch_votes
  add constraint lunch_votes_vote_id_key unique (vote_id);

alter table public.lunch_notifications
  drop constraint lunch_notifications_notification_type_check;

alter table public.lunch_notifications
  add constraint lunch_notifications_notification_type_check
  check (notification_type in ('poll_closed', 'poll_updated'));

create table public.app_policy_documents (
  policy_key text primary key,
  policy_version text not null,
  updated_at timestamptz not null default now()
);

insert into public.app_policy_documents (policy_key, policy_version)
values
  ('privacy_policy', '1.0'),
  ('terms_of_use', '1.0'),
  ('community_guidelines', '1.0'),
  ('user_generated_content', '1.0'),
  ('acceptable_use', '1.0'),
  ('safety_guidelines', '1.0'),
  ('copyright_and_intellectual_property', '1.0'),
  ('children_and_age', '1.0'),
  ('data_and_account_deletion', '1.0'),
  ('tracking_and_cookies', '1.0'),
  ('accessibility', '1.0'),
  ('payments_and_refunds', '1.0');

create table public.policy_acceptances (
  user_id uuid not null references auth.users (id) on delete cascade,
  policy_key text not null references public.app_policy_documents (policy_key),
  policy_version text not null,
  accepted_at timestamptz not null default now(),
  primary key (user_id, policy_key, policy_version)
);

alter table public.app_policy_documents enable row level security;
alter table public.policy_acceptances enable row level security;
revoke all on table public.app_policy_documents, public.policy_acceptances
  from public, anon, authenticated;

create or replace function private.record_signup_policy_acceptance()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if jsonb_typeof(new.raw_user_meta_data -> 'legal_policy_versions') = 'object'
  then
    insert into public.policy_acceptances (
      user_id, policy_key, policy_version
    )
    select
      new.id,
      accepted.policy_key,
      accepted.policy_version
    from jsonb_each_text(new.raw_user_meta_data -> 'legal_policy_versions')
      as accepted(policy_key, policy_version)
    join public.app_policy_documents current_policy
      on current_policy.policy_key = accepted.policy_key
      and current_policy.policy_version = accepted.policy_version
    on conflict (user_id, policy_key, policy_version) do nothing;
  end if;
  return new;
end;
$$;

revoke all on function private.record_signup_policy_acceptance()
  from public, anon, authenticated;

create trigger record_signup_policy_acceptance
after insert on auth.users
for each row execute function private.record_signup_policy_acceptance();

create or replace function public.get_policy_acceptance_status()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception using errcode = '42501', message = 'Authentication required.';
  end if;

  return jsonb_build_object(
    'current_versions',
    coalesce((
      select jsonb_object_agg(d.policy_key, d.policy_version)
      from public.app_policy_documents d
    ), '{}'::jsonb),
    'accepted_versions',
    coalesce((
      select jsonb_object_agg(a.policy_key, a.policy_version)
      from (
        select distinct on (p.policy_key)
          p.policy_key, p.policy_version
        from public.policy_acceptances p
        where p.user_id = auth.uid()
        order by p.policy_key, p.accepted_at desc, p.policy_version desc
      ) a
    ), '{}'::jsonb)
  );
end;
$$;

create or replace function public.accept_current_policy_versions(
  p_versions jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_current_versions jsonb;
begin
  if auth.uid() is null then
    raise exception using errcode = '42501', message = 'Authentication required.';
  end if;
  if jsonb_typeof(p_versions) is distinct from 'object' then
    raise exception using errcode = '22023', message = 'Policy versions are invalid.';
  end if;

  select coalesce(jsonb_object_agg(d.policy_key, d.policy_version), '{}'::jsonb)
    into v_current_versions
  from public.app_policy_documents d;
  if p_versions <> v_current_versions then
    raise exception using errcode = '22023', message = 'Review the current policy versions before accepting.';
  end if;

  insert into public.policy_acceptances (
    user_id, policy_key, policy_version
  )
  select auth.uid(), d.policy_key, d.policy_version
  from public.app_policy_documents d
  on conflict (user_id, policy_key, policy_version) do nothing;
end;
$$;

create or replace function public.get_current_policy_versions()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_object_agg(d.policy_key, d.policy_version), '{}'::jsonb)
  from public.app_policy_documents d;
$$;

revoke all on function public.get_policy_acceptance_status()
  from public, anon, authenticated;
revoke all on function public.accept_current_policy_versions(jsonb)
  from public, anon, authenticated;
revoke all on function public.get_current_policy_versions()
  from public, anon, authenticated;
grant execute on function public.get_policy_acceptance_status()
  to authenticated;
grant execute on function public.accept_current_policy_versions(jsonb)
  to authenticated;
grant execute on function public.get_current_policy_versions()
  to anon, authenticated;

create or replace function private.lunch_group_snapshot(p_group_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', g.id,
    'name', g.name,
    'invite_code', g.invite_code,
    'is_creator', g.created_by = auth.uid(),
    'deadline', g.deadline,
    'is_closed', g.deadline <= now(),
    'vote_count', (
      select count(*)::integer
      from public.lunch_votes v
      where v.group_id = g.id
        and v.restaurant_id is not null
    ),
    'my_vote', (
      select jsonb_build_object(
        'vote_id', v.vote_id,
        'restaurant_id', v.restaurant_id,
        'member_name', v.member_name,
        'restaurant_name', r.name
      )
      from public.lunch_votes v
      join public.lunch_restaurants r
        on r.group_id = v.group_id and r.id = v.restaurant_id
      where v.group_id = g.id
        and v.user_id = auth.uid()
    ),
    'restaurants', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'id', r.id,
          'name', r.name,
          'description', r.description,
          'image_path', r.image_path,
          'vote_count', (
            select count(*)::integer
            from public.lunch_votes v
            where v.restaurant_id = r.id
          )
        )
        order by r.position
      )
      from public.lunch_restaurants r
      where r.group_id = g.id
    ), '[]'::jsonb)
  )
  from public.lunch_groups g
  where g.id = p_group_id;
$$;

create or replace function public.update_lunch_group(
  p_invite_code text,
  p_group_name text,
  p_deadline timestamptz,
  p_restaurants jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_group_id uuid;
  v_created_by uuid;
  v_group_name text := btrim(p_group_name);
  v_restaurant jsonb;
  v_restaurant_id uuid;
  v_restaurant_name text;
  v_description text;
  v_image_path text;
  v_position integer := 0;
begin
  if auth.uid() is null then
    raise exception using errcode = '42501', message = 'Authentication required.';
  end if;
  if v_group_name is null or char_length(v_group_name) not between 1 and 80 then
    raise exception using errcode = '22023', message = 'Poll name must be 1 to 80 characters.';
  end if;
  if p_deadline is null or p_deadline <= now() then
    raise exception using errcode = '22023', message = 'Poll deadline must be in the future.';
  end if;
  if p_restaurants is null
    or jsonb_typeof(p_restaurants) <> 'array'
    or jsonb_array_length(p_restaurants) not between 2 and 20 then
    raise exception using errcode = '22023', message = 'Add between 2 and 20 restaurants.';
  end if;

  select g.id, g.created_by
    into v_group_id, v_created_by
  from public.lunch_groups g
  where g.invite_code = upper(btrim(p_invite_code))
  for update;
  if v_group_id is null then
    raise exception using errcode = '22023', message = 'Poll not found.';
  end if;
  if v_created_by <> auth.uid() then
    raise exception using errcode = '42501', message = 'Only the poll creator can edit this poll.';
  end if;
  for v_restaurant in select value from jsonb_array_elements(p_restaurants)
  loop
    if jsonb_typeof(v_restaurant) <> 'object' then
      raise exception using errcode = '22023', message = 'Each restaurant must be an object.';
    end if;
    v_restaurant_name := btrim(v_restaurant ->> 'name');
    v_description := btrim(v_restaurant ->> 'description');
    v_image_path := nullif(btrim(v_restaurant ->> 'image_path'), '');

    if v_restaurant_name is null
      or char_length(v_restaurant_name) not between 1 and 80 then
      raise exception using errcode = '22023', message = 'Restaurant names must be 1 to 80 characters.';
    end if;
    if v_description is null
      or char_length(v_description) not between 1 and 240 then
      raise exception using errcode = '22023', message = 'Restaurant descriptions must be 1 to 240 characters.';
    end if;
    if v_image_path is not null
      and v_image_path not like auth.uid()::text || '/%' then
      raise exception using errcode = '42501', message = 'Restaurant image must belong to the current account.';
    end if;
    if v_restaurant ? 'id'
      and jsonb_typeof(v_restaurant -> 'id') is distinct from 'string' then
      raise exception using errcode = '22023', message = 'Restaurant ID is invalid.';
    end if;
    v_restaurant_id := nullif(v_restaurant ->> 'id', '')::uuid;
    if v_restaurant_id is not null and not exists (
      select 1
      from public.lunch_restaurants r
      where r.id = v_restaurant_id and r.group_id = v_group_id
    ) then
      raise exception using errcode = '42501', message = 'Restaurant does not belong to this poll.';
    end if;
    if exists (
      select 1
      from jsonb_array_elements(p_restaurants) item(value)
      where lower(btrim(item.value ->> 'name')) = lower(v_restaurant_name)
      group by lower(btrim(item.value ->> 'name'))
      having count(*) > 1
    ) then
      raise exception using errcode = '22023', message = 'Restaurant names must be unique.';
    end if;
    if v_restaurant_id is not null and exists (
      select 1
      from jsonb_array_elements(p_restaurants) item(value)
      where item.value ->> 'id' = v_restaurant_id::text
      group by item.value ->> 'id'
      having count(*) > 1
    ) then
      raise exception using errcode = '22023', message = 'Restaurant IDs must be unique.';
    end if;
  end loop;

  update public.lunch_votes v
  set restaurant_id = null, dish_id = null
  where v.group_id = v_group_id
    and v.restaurant_id in (
      select r.id
      from public.lunch_restaurants r
      where r.group_id = v_group_id
        and not exists (
          select 1
          from jsonb_array_elements(p_restaurants) item(value)
          where item.value ->> 'id' = r.id::text
        )
    );

  delete from public.lunch_restaurants r
  where r.group_id = v_group_id
    and not exists (
      select 1
      from jsonb_array_elements(p_restaurants) item(value)
      where item.value ->> 'id' = r.id::text
    );

  update public.lunch_restaurants r
  set name = '__edit__' || r.id::text,
      position = r.position + 100
  where r.group_id = v_group_id;

  update public.lunch_groups
  set name = v_group_name,
      deadline = p_deadline,
      deadline_notification_sent_at = null,
      deadline_notification_claimed_at = null
  where id = v_group_id;

  for v_restaurant in select value from jsonb_array_elements(p_restaurants)
  loop
    v_restaurant_id := nullif(v_restaurant ->> 'id', '')::uuid;
    v_restaurant_name := btrim(v_restaurant ->> 'name');
    v_description := btrim(v_restaurant ->> 'description');
    v_image_path := nullif(btrim(v_restaurant ->> 'image_path'), '');

    if v_restaurant_id is null then
      insert into public.lunch_restaurants (
        group_id, name, description, image_path, position
      )
      values (
        v_group_id, v_restaurant_name, v_description, v_image_path, v_position
      );
    else
      update public.lunch_restaurants
      set name = v_restaurant_name,
          description = v_description,
          image_path = v_image_path,
          position = v_position
      where id = v_restaurant_id and group_id = v_group_id;
    end if;
    v_position := v_position + 1;
  end loop;

  insert into public.lunch_notifications (
    user_id, group_id, notification_type, title, body
  )
  select
    p.user_id,
    v_group_id,
    'poll_updated',
    'Lunch poll updated',
    format(
      'The poll "%s" changed. Review the options and cast or update your vote.',
      v_group_name
    )
  from public.lunch_participants p
  where p.group_id = v_group_id
  on conflict (user_id, group_id, notification_type)
  do update set
    title = excluded.title,
    body = excluded.body,
    created_at = now(),
    read_at = null;

  return private.lunch_group_snapshot(v_group_id);
end;
$$;

create or replace function public.update_lunch_group_deadline(
  p_invite_code text,
  p_deadline timestamptz
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_group_name text;
  v_restaurants jsonb;
begin
  select g.name, coalesce((
    select jsonb_agg(
      jsonb_build_object(
        'id', r.id,
        'name', r.name,
        'description', r.description,
        'image_path', r.image_path
      )
      order by r.position
    )
    from public.lunch_restaurants r
    where r.group_id = g.id
  ), '[]'::jsonb)
  into v_group_name, v_restaurants
  from public.lunch_groups g
  where g.invite_code = upper(btrim(p_invite_code));

  return public.update_lunch_group(
    p_invite_code,
    v_group_name,
    p_deadline,
    v_restaurants
  );
end;
$$;

create or replace function public.delete_lunch_group(p_invite_code text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_deleted_id uuid;
begin
  if auth.uid() is null then
    raise exception using errcode = '42501', message = 'Authentication required.';
  end if;

  delete from public.lunch_groups g
  where g.invite_code = upper(btrim(p_invite_code))
    and g.created_by = auth.uid()
  returning g.id into v_deleted_id;

  if v_deleted_id is null then
    raise exception using errcode = '42501', message = 'Poll not found or you are not its creator.';
  end if;
end;
$$;

create or replace function public.get_lunch_notifications()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception using errcode = '42501', message = 'Authentication required.';
  end if;
  return coalesce((
    select jsonb_agg(
      jsonb_build_object(
        'id', n.id,
        'group_id', n.group_id,
        'invite_code', g.invite_code,
        'notification_type', n.notification_type,
        'title', n.title,
        'body', n.body,
        'created_at', n.created_at,
        'read_at', n.read_at
      )
      order by n.created_at desc
    )
    from public.lunch_notifications n
    join public.lunch_groups g on g.id = n.group_id
    where n.user_id = auth.uid()
  ), '[]'::jsonb);
end;
$$;

revoke all on function private.lunch_group_snapshot(uuid)
  from public, anon, authenticated;
revoke all on function public.update_lunch_group(text, text, timestamptz, jsonb)
  from public, anon, authenticated;
revoke all on function public.update_lunch_group_deadline(text, timestamptz)
  from public, anon, authenticated;
revoke all on function public.delete_lunch_group(text)
  from public, anon, authenticated;
revoke all on function public.get_lunch_notifications()
  from public, anon, authenticated;

grant execute on function public.update_lunch_group(text, text, timestamptz, jsonb)
  to authenticated;
grant execute on function public.update_lunch_group_deadline(text, timestamptz)
  to authenticated;
grant execute on function public.delete_lunch_group(text)
  to authenticated;
grant execute on function public.get_lunch_notifications()
  to authenticated;

notify pgrst, 'reload schema';
