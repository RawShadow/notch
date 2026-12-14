-- One row per planner item (task, note, class, subject, settings, attendance month, focus day), owned by one signed-in user.
create table public.items (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  id text not null check (char_length(id) between 1 and 200),
  data jsonb not null check (jsonb_typeof(data) = 'object' and octet_length(data::text) < 1000000),
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

alter table public.items enable row level security;

create policy "Read own items" on public.items for select to authenticated using ((select auth.uid()) = user_id);
create policy "Add own items" on public.items for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "Change own items" on public.items for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "Delete own items" on public.items for delete to authenticated using ((select auth.uid()) = user_id);

-- Deep-merge two JSON objects: nested objects merge; arrays, plain values and null replace.
create or replace function public.jsonb_merge(a jsonb, b jsonb)
returns jsonb
language plpgsql
immutable
set search_path = ''
as $$
declare
  k text;
  v jsonb;
  r jsonb;
begin
  if a is null or jsonb_typeof(a) <> 'object' or b is null or jsonb_typeof(b) <> 'object' then
    return b;
  end if;
  r := a;
  for k, v in select e.key, e.value from jsonb_each(b) as e loop
    if jsonb_typeof(r -> k) = 'object' and jsonb_typeof(v) = 'object' then
      r := jsonb_set(r, array[k], public.jsonb_merge(r -> k, v));
    else
      r := r || jsonb_build_object(k, v);
    end if;
  end loop;
  return r;
end;
$$;

-- Merge a partial change into one item in a single statement, so two devices editing the same item don't overwrite each other.
create or replace function public.item_patch(p_id text, p_patch jsonb)
returns jsonb
language sql
security invoker
set search_path = ''
as $$
  insert into public.items as t (user_id, id, data)
  values (auth.uid(), p_id, p_patch)
  on conflict (user_id, id) do update
    set data = public.jsonb_merge(t.data, excluded.data)
  returning t.data;
$$;

create or replace function public.items_touch()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

create trigger items_touch before update on public.items for each row execute function public.items_touch();

revoke execute on function public.jsonb_merge(jsonb, jsonb) from public, anon;
revoke execute on function public.item_patch(text, jsonb) from public, anon;
revoke execute on function public.items_touch() from public, anon, authenticated;
grant execute on function public.jsonb_merge(jsonb, jsonb) to authenticated;
grant execute on function public.item_patch(text, jsonb) to authenticated;

-- Live updates between the laptop and the phone.
alter publication supabase_realtime add table public.items;
