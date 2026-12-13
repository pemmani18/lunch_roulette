alter table public.lunch_groups
  add column deadline timestamptz not null default (now() + interval '1 day'),
  add column deadline_notification_sent_at timestamptz,
  add column deadline_notification_claimed_at timestamptz;

alter table public.lunch_restaurants
  add column description text not null default '',
  add column image_path text;

alter table public.lunch_votes
  alter column dish_id drop not null;

create table public.lunch_notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  group_id uuid not null references public.lunch_groups (id) on delete cascade,
  notification_type text not null check (notification_type = 'poll_closed'),
  title text not null check (char_length(title) between 1 and 120),
  body text not null check (char_length(body) between 1 and 500),
  created_at timestamptz not null default now(),
  read_at timestamptz,
  unique (user_id, group_id, notification_type)
);

create index lunch_notifications_user_created_idx
  on public.lunch_notifications (user_id, created_at desc);

create table public.lunch_push_tokens (
  token text primary key check (char_length(token) between 1 and 4096),
  user_id uuid not null references auth.users (id) on delete cascade,
  platform text not null check (platform in ('android', 'ios')),
  updated_at timestamptz not null default now()
);

create table public.lunch_participants (
  group_id uuid not null references public.lunch_groups (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  member_name text not null check (char_length(member_name) between 1 and 60),
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id)
);

insert into public.lunch_participants (group_id, user_id, member_name)
select v.group_id, v.user_id, v.member_name
from public.lunch_votes v
on conflict (group_id, user_id) do nothing;

insert into public.lunch_participants (group_id, user_id, member_name)
select g.id, g.created_by,
  coalesce(
    left(nullif(btrim(u.raw_user_meta_data ->> 'display_name'), ''), 60),
    'Host'
  )
from public.lunch_groups g
join auth.users u on u.id = g.created_by
on conflict (group_id, user_id) do nothing;

alter table public.lunch_notifications enable row level security;
alter table public.lunch_push_tokens enable row level security;
alter table public.lunch_participants enable row level security;
revoke all on table
  public.lunch_notifications,
  public.lunch_push_tokens,
  public.lunch_participants
  from public, anon, authenticated;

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
    ),
    'my_vote', (
      select jsonb_build_object(
        'member_name', v.member_name,
        'restaurant_name', r.name
      )
      from public.lunch_votes v
      join public.lunch_restaurants r on r.id = v.restaurant_id
      where v.group_id = g.id and v.user_id = auth.uid()
    ),
    'restaurants', coalesce((
      select jsonb_agg(
        jsonb_build_object(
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

drop function public.create_lunch_group(text, jsonb);

create function public.create_lunch_group(
  p_group_name text,
  p_restaurants jsonb,
  p_deadline timestamptz
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_group_id uuid;
  v_group_name text := btrim(p_group_name);
  v_invite_code text;
  v_restaurant jsonb;
  v_restaurant_name text;
  v_description text;
  v_image_path text;
  v_restaurant_id uuid;
  v_position integer := 0;
begin
  if auth.uid() is null then
    raise exception using errcode = '42501', message = 'Authentication required.';
  end if;
  if v_group_name is null or char_length(v_group_name) not between 1 and 80 then
    raise exception using errcode = '22023', message = 'Group name must be 1 to 80 characters.';
  end if;
  if p_deadline is null or p_deadline <= now() then
    raise exception using errcode = '22023', message = 'Poll deadline must be in the future.';
  end if;
  if p_restaurants is null or jsonb_typeof(p_restaurants) <> 'array'
    or jsonb_array_length(p_restaurants) not between 2 and 20 then
    raise exception using errcode = '22023', message = 'Add between 2 and 20 restaurants.';
  end if;

  for v_restaurant in select value from jsonb_array_elements(p_restaurants)
  loop
    if jsonb_typeof(v_restaurant) <> 'object' then
      raise exception using errcode = '22023', message = 'Each restaurant must be an object.';
    end if;
    v_restaurant_name := btrim(v_restaurant ->> 'name');
    v_description := btrim(v_restaurant ->> 'description');
    v_image_path := nullif(btrim(v_restaurant ->> 'image_path'), '');

    if v_restaurant_name is null or char_length(v_restaurant_name) not between 1 and 80 then
      raise exception using errcode = '22023', message = 'Restaurant names must be 1 to 80 characters.';
    end if;
    if v_description is null or char_length(v_description) not between 1 and 240 then
      raise exception using errcode = '22023', message = 'Restaurant descriptions must be 1 to 240 characters.';
    end if;
    if v_image_path is not null and v_image_path not like auth.uid()::text || '/%' then
      raise exception using errcode = '42501', message = 'Restaurant image must belong to the current account.';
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
  end loop;

  loop
    v_invite_code := upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10));
    begin
      insert into public.lunch_groups (name, invite_code, created_by, deadline)
      values (v_group_name, v_invite_code, auth.uid(), p_deadline)
      returning id into v_group_id;
      exit;
    exception when unique_violation then
      if exists (
        select 1 from public.lunch_groups where invite_code = v_invite_code
      ) then
        continue;
      end if;
      raise;
    end;
  end loop;

  insert into public.lunch_participants (group_id, user_id, member_name)
  values (
    v_group_id,
    auth.uid(),
    coalesce(
      left(nullif(btrim(auth.jwt() -> 'user_metadata' ->> 'display_name'), ''), 60),
      'Host'
    )
  );

  for v_restaurant in select value from jsonb_array_elements(p_restaurants)
  loop
    v_restaurant_name := btrim(v_restaurant ->> 'name');
    v_description := btrim(v_restaurant ->> 'description');
    v_image_path := nullif(btrim(v_restaurant ->> 'image_path'), '');
    insert into public.lunch_restaurants (
      group_id, name, description, image_path, position
    )
    values (
      v_group_id, v_restaurant_name, v_description, v_image_path, v_position
    )
    returning id into v_restaurant_id;
    v_position := v_position + 1;
  end loop;

  return private.lunch_group_snapshot(v_group_id);
end;
$$;

create or replace function public.get_lunch_group(p_invite_code text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_group_id uuid;
begin
  if auth.uid() is null then
    raise exception using errcode = '42501', message = 'Authentication required.';
  end if;

  select g.id into v_group_id
  from public.lunch_groups g
  where g.invite_code = upper(btrim(p_invite_code));

  if v_group_id is null then return null; end if;
  return private.lunch_group_snapshot(v_group_id);
end;
$$;

drop function public.cast_lunch_vote(text, text, text, text);

create function public.cast_lunch_vote(
  p_invite_code text,
  p_member_name text,
  p_restaurant_name text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_group_id uuid;
  v_deadline timestamptz;
  v_restaurant_id uuid;
  v_member_name text := btrim(p_member_name);
begin
  if auth.uid() is null then
    raise exception using errcode = '42501', message = 'Authentication required.';
  end if;
  if v_member_name is null or char_length(v_member_name) not between 1 and 60 then
    raise exception using errcode = '22023', message = 'Member name must be 1 to 60 characters.';
  end if;

  select g.id, g.deadline into v_group_id, v_deadline
  from public.lunch_groups g
  where g.invite_code = upper(btrim(p_invite_code));
  if v_group_id is null then
    raise exception using errcode = '22023', message = 'Group not found.';
  end if;
  if v_deadline <= now() then
    raise exception using errcode = '22023', message = 'This poll has closed.';
  end if;

  select r.id into v_restaurant_id
  from public.lunch_restaurants r
  where r.group_id = v_group_id and r.name = p_restaurant_name;
  if v_restaurant_id is null then
    raise exception using errcode = '22023', message = 'Selected restaurant is not in this group.';
  end if;

  insert into public.lunch_participants (group_id, user_id, member_name)
  values (v_group_id, auth.uid(), v_member_name)
  on conflict (group_id, user_id) do update
  set member_name = excluded.member_name;

  insert into public.lunch_votes (
    group_id, user_id, member_name, restaurant_id, dish_id
  )
  values (v_group_id, auth.uid(), v_member_name, v_restaurant_id, null)
  on conflict (group_id, user_id) do update
  set member_name = excluded.member_name,
      restaurant_id = excluded.restaurant_id,
      dish_id = null,
      updated_at = now();
end;
$$;

create or replace function public.join_lunch_group(
  p_invite_code text,
  p_member_name text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_group_id uuid;
  v_member_name text := btrim(p_member_name);
begin
  if auth.uid() is null then
    raise exception using errcode = '42501', message = 'Authentication required.';
  end if;
  if v_member_name is null or char_length(v_member_name) not between 1 and 60 then
    raise exception using errcode = '22023', message = 'Member name must be 1 to 60 characters.';
  end if;

  select g.id into v_group_id
  from public.lunch_groups g
  where g.invite_code = upper(btrim(p_invite_code));
  if v_group_id is null then
    raise exception using errcode = '22023', message = 'Group not found.';
  end if;

  insert into public.lunch_participants (group_id, user_id, member_name)
  values (v_group_id, auth.uid(), v_member_name)
  on conflict (group_id, user_id) do update
  set member_name = excluded.member_name;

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
  v_group_id uuid;
begin
  if auth.uid() is null then
    raise exception using errcode = '42501', message = 'Authentication required.';
  end if;
  if p_deadline is null or p_deadline <= now() then
    raise exception using errcode = '22023', message = 'Poll deadline must be in the future.';
  end if;

  update public.lunch_groups g
  set deadline = p_deadline
  where g.invite_code = upper(btrim(p_invite_code))
    and g.created_by = auth.uid()
    and g.deadline > now()
  returning g.id into v_group_id;
  if v_group_id is null then
    raise exception using errcode = '42501', message = 'Only the poll creator can edit an open poll deadline.';
  end if;
  return private.lunch_group_snapshot(v_group_id);
end;
$$;

create or replace function public.get_participated_lunch_polls()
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
    select jsonb_agg(private.lunch_group_snapshot(p.group_id) order by g.created_at desc)
    from public.lunch_participants p
    join public.lunch_groups g on g.id = p.group_id
    where p.user_id = auth.uid()
  ), '[]'::jsonb);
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

create or replace function public.mark_lunch_notification_read(p_notification_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception using errcode = '42501', message = 'Authentication required.';
  end if;
  update public.lunch_notifications
  set read_at = coalesce(read_at, now())
  where id = p_notification_id and user_id = auth.uid();
end;
$$;

create or replace function public.register_lunch_push_token(
  p_token text,
  p_platform text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception using errcode = '42501', message = 'Authentication required.';
  end if;
  if p_token is null or char_length(p_token) not between 1 and 4096
    or p_platform not in ('android', 'ios') then
    raise exception using errcode = '22023', message = 'Invalid push token.';
  end if;

  insert into public.lunch_push_tokens (token, user_id, platform)
  values (p_token, auth.uid(), p_platform)
  on conflict (token) do update
  set user_id = excluded.user_id,
      platform = excluded.platform,
      updated_at = now();
end;
$$;

create or replace function public.remove_lunch_push_token(p_token text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception using errcode = '42501', message = 'Authentication required.';
  end if;
  delete from public.lunch_push_tokens
  where token = p_token and user_id = auth.uid();
end;
$$;

revoke all on function private.lunch_group_snapshot(uuid) from public, anon, authenticated;
revoke all on function public.create_lunch_group(text, jsonb, timestamptz) from public, anon, authenticated;
revoke all on function public.get_lunch_group(text) from public, anon, authenticated;
revoke all on function public.cast_lunch_vote(text, text, text) from public, anon, authenticated;
revoke all on function public.join_lunch_group(text, text) from public, anon, authenticated;
revoke all on function public.update_lunch_group_deadline(text, timestamptz) from public, anon, authenticated;
revoke all on function public.get_participated_lunch_polls() from public, anon, authenticated;
revoke all on function public.get_lunch_notifications() from public, anon, authenticated;
revoke all on function public.mark_lunch_notification_read(uuid) from public, anon, authenticated;
revoke all on function public.register_lunch_push_token(text, text) from public, anon, authenticated;
revoke all on function public.remove_lunch_push_token(text) from public, anon, authenticated;

grant execute on function public.create_lunch_group(text, jsonb, timestamptz) to authenticated;
grant execute on function public.get_lunch_group(text) to authenticated;
grant execute on function public.cast_lunch_vote(text, text, text) to authenticated;
grant execute on function public.join_lunch_group(text, text) to authenticated;
grant execute on function public.update_lunch_group_deadline(text, timestamptz) to authenticated;
grant execute on function public.get_participated_lunch_polls() to authenticated;
grant execute on function public.get_lunch_notifications() to authenticated;
grant execute on function public.mark_lunch_notification_read(uuid) to authenticated;
grant execute on function public.register_lunch_push_token(text, text) to authenticated;
grant execute on function public.remove_lunch_push_token(text) to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('restaurant-images', 'restaurant-images', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create policy "Public can read restaurant images"
  on storage.objects for select
  using (bucket_id = 'restaurant-images');

create policy "Users upload restaurant images under their own folder"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'restaurant-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "Users update restaurant images under their own folder"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'restaurant-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'restaurant-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "Users delete restaurant images under their own folder"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'restaurant-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
