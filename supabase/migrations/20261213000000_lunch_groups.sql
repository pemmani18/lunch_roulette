create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create table public.lunch_groups (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 1 and 80),
  invite_code text not null unique
    check (invite_code ~ '^[A-F0-9]{10}$'),
  created_by uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);

create table public.lunch_restaurants (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.lunch_groups (id) on delete cascade,
  name text not null check (char_length(name) between 1 and 80),
  position smallint not null check (position >= 0),
  unique (group_id, id),
  unique (group_id, position)
);

create unique index lunch_restaurants_group_name_unique
  on public.lunch_restaurants (group_id, lower(name));

create table public.lunch_dishes (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null
    references public.lunch_restaurants (id) on delete cascade,
  name text not null check (char_length(name) between 1 and 120),
  position smallint not null check (position >= 0),
  unique (restaurant_id, id),
  unique (restaurant_id, position)
);

create unique index lunch_dishes_restaurant_name_unique
  on public.lunch_dishes (restaurant_id, lower(name));

create table public.lunch_votes (
  group_id uuid not null references public.lunch_groups (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  member_name text not null check (char_length(member_name) between 1 and 60),
  restaurant_id uuid not null,
  dish_id uuid not null,
  updated_at timestamptz not null default now(),
  primary key (group_id, user_id),
  foreign key (group_id, restaurant_id)
    references public.lunch_restaurants (group_id, id) on delete cascade,
  foreign key (restaurant_id, dish_id)
    references public.lunch_dishes (restaurant_id, id) on delete cascade
);

create index lunch_votes_restaurant_idx on public.lunch_votes (restaurant_id);
create index lunch_votes_dish_idx on public.lunch_votes (dish_id);

alter table public.lunch_groups enable row level security;
alter table public.lunch_restaurants enable row level security;
alter table public.lunch_dishes enable row level security;
alter table public.lunch_votes enable row level security;

revoke all on table
  public.lunch_groups,
  public.lunch_restaurants,
  public.lunch_dishes,
  public.lunch_votes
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
    'vote_count', (
      select count(*)::integer
      from public.lunch_votes v
      where v.group_id = g.id
    ),
    'restaurants', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'name', r.name,
          'vote_count', (
            select count(*)::integer
            from public.lunch_votes v
            where v.restaurant_id = r.id
          ),
          'dishes', coalesce((
            select jsonb_agg(
              jsonb_build_object(
                'name', d.name,
                'vote_count', (
                  select count(*)::integer
                  from public.lunch_votes v
                  where v.dish_id = d.id
                )
              )
              order by d.position
            )
            from public.lunch_dishes d
            where d.restaurant_id = r.id
          ), '[]'::jsonb)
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

create or replace function public.create_lunch_group(
  p_group_name text,
  p_restaurants jsonb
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
  v_restaurant_id uuid;
  v_dish jsonb;
  v_dish_name text;
  v_position integer := 0;
  v_dish_position integer;
begin
  if auth.uid() is null then
    raise exception using errcode = '42501', message = 'Authentication required.';
  end if;
  if v_group_name is null or char_length(v_group_name) not between 1 and 80 then
    raise exception using errcode = '22023', message = 'Group name must be 1 to 80 characters.';
  end if;
  if p_restaurants is null or jsonb_typeof(p_restaurants) <> 'array' then
    raise exception using errcode = '22023', message = 'Restaurants must be a JSON array.';
  end if;
  if jsonb_array_length(p_restaurants) not between 2 and 20 then
    raise exception using errcode = '22023', message = 'Add between 2 and 20 restaurants.';
  end if;

  for v_restaurant in select value from jsonb_array_elements(p_restaurants)
  loop
    if jsonb_typeof(v_restaurant) <> 'object' then
      raise exception using errcode = '22023', message = 'Each restaurant must be an object.';
    end if;
    v_restaurant_name := btrim(v_restaurant ->> 'name');
    if v_restaurant_name is null or char_length(v_restaurant_name) not between 1 and 80 then
      raise exception using errcode = '22023', message = 'Restaurant names must be 1 to 80 characters.';
    end if;
    if jsonb_typeof(v_restaurant -> 'dishes') is distinct from 'array' then
      raise exception using errcode = '22023', message = 'Each restaurant needs a dish array.';
    end if;
    if jsonb_array_length(v_restaurant -> 'dishes') not between 1 and 30 then
      raise exception using errcode = '22023', message = 'Each restaurant needs between 1 and 30 dishes.';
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

    for v_dish in select value from jsonb_array_elements(v_restaurant -> 'dishes')
    loop
      if jsonb_typeof(v_dish) <> 'string' then
        raise exception using errcode = '22023', message = 'Dish names must be strings.';
      end if;
      v_dish_name := btrim(v_dish #>> '{}');
      if v_dish_name is null or char_length(v_dish_name) not between 1 and 120 then
        raise exception using errcode = '22023', message = 'Dish names must be 1 to 120 characters.';
      end if;
    end loop;
  end loop;

  loop
    v_invite_code := upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10));
    begin
      insert into public.lunch_groups (name, invite_code, created_by)
      values (v_group_name, v_invite_code, auth.uid())
      returning id into v_group_id;
      exit;
    exception when unique_violation then
      -- Retry only the generated invite-code collision.
      if exists (
        select 1 from public.lunch_groups where invite_code = v_invite_code
      ) then
        continue;
      end if;
      raise;
    end;
  end loop;

  for v_restaurant in select value from jsonb_array_elements(p_restaurants)
  loop
    v_restaurant_name := btrim(v_restaurant ->> 'name');
    insert into public.lunch_restaurants (group_id, name, position)
    values (v_group_id, v_restaurant_name, v_position)
    returning id into v_restaurant_id;

    v_dish_position := 0;
    for v_dish in select value from jsonb_array_elements(v_restaurant -> 'dishes')
    loop
      v_dish_name := btrim(v_dish #>> '{}');
      insert into public.lunch_dishes (restaurant_id, name, position)
      values (v_restaurant_id, v_dish_name, v_dish_position);
      v_dish_position := v_dish_position + 1;
    end loop;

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

  select g.id
  into v_group_id
  from public.lunch_groups g
  where g.invite_code = upper(btrim(p_invite_code));

  if v_group_id is null then
    return null;
  end if;
  return private.lunch_group_snapshot(v_group_id);
end;
$$;

create or replace function public.cast_lunch_vote(
  p_invite_code text,
  p_member_name text,
  p_restaurant_name text,
  p_dish_name text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_group_id uuid;
  v_restaurant_id uuid;
  v_dish_id uuid;
  v_member_name text := btrim(p_member_name);
begin
  if auth.uid() is null then
    raise exception using errcode = '42501', message = 'Authentication required.';
  end if;
  if v_member_name is null or char_length(v_member_name) not between 1 and 60 then
    raise exception using errcode = '22023', message = 'Member name must be 1 to 60 characters.';
  end if;

  select g.id
  into v_group_id
  from public.lunch_groups g
  where g.invite_code = upper(btrim(p_invite_code));
  if v_group_id is null then
    raise exception using errcode = '22023', message = 'Group not found.';
  end if;

  select r.id, d.id
  into v_restaurant_id, v_dish_id
  from public.lunch_restaurants r
  join public.lunch_dishes d on d.restaurant_id = r.id
  where r.group_id = v_group_id
    and r.name = p_restaurant_name
    and d.name = p_dish_name;
  if v_restaurant_id is null or v_dish_id is null then
    raise exception using errcode = '22023', message = 'Selected restaurant or dish is not in this group.';
  end if;

  insert into public.lunch_votes (
    group_id, user_id, member_name, restaurant_id, dish_id
  )
  values (
    v_group_id, auth.uid(), v_member_name, v_restaurant_id, v_dish_id
  )
  on conflict (group_id, user_id) do update
  set member_name = excluded.member_name,
      restaurant_id = excluded.restaurant_id,
      dish_id = excluded.dish_id,
      updated_at = now();
end;
$$;

revoke all on function private.lunch_group_snapshot(uuid) from public, anon, authenticated;
revoke all on function public.create_lunch_group(text, jsonb) from public, anon, authenticated;
revoke all on function public.get_lunch_group(text) from public, anon, authenticated;
revoke all on function public.cast_lunch_vote(text, text, text, text) from public, anon, authenticated;

grant execute on function public.create_lunch_group(text, jsonb) to authenticated;
grant execute on function public.get_lunch_group(text) to authenticated;
grant execute on function public.cast_lunch_vote(text, text, text, text) to authenticated;
