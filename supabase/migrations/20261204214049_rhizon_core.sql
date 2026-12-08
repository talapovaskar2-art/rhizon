-- Bootstrap for the dedicated RHIZON project; RLS also covers private data rows.
create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null default '', language text not null default 'ru' check(language in ('ru','en'))
);
create table public.devices (
 id uuid primary key, user_id uuid not null references auth.users(id) on delete cascade,
 name text not null, created_at timestamptz not null default now(), unique(id,user_id)
);
create table public.plants (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 name text not null, species text, planted_at date, created_at timestamptz not null default now(), unique(id,user_id)
);
create table public.measurements (
 id uuid primary key, user_id uuid not null references auth.users(id) on delete cascade,
 device_id uuid, plant_id uuid, captured_at timestamptz not null,
 temperature double precision, moisture double precision check(moisture between 0 and 100),
 analysis jsonb, image_path text,
 foreign key(device_id,user_id) references public.devices(id,user_id),
 foreign key(plant_id,user_id) references public.plants(id,user_id), unique(id,user_id)
);
create table public.root_images (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 measurement_id uuid not null, storage_path text not null,
 foreign key(measurement_id,user_id) references public.measurements(id,user_id) on delete cascade
);
create table public.ai_analyses (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 measurement_id uuid not null, method text not null, result jsonb not null,
 validated boolean not null default false,
 foreign key(measurement_id,user_id) references public.measurements(id,user_id) on delete cascade
);
create table public.root_models (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 measurement_id uuid not null, kind text not null check(kind in ('2d','3d')),
 storage_path text, calibrated boolean not null default false,
 foreign key(measurement_id,user_id) references public.measurements(id,user_id) on delete cascade
);
create table public.notifications (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 message text not null, read_at timestamptz, created_at timestamptz not null default now()
);
-- Only server-managed integration metadata; tokens are never stored in exposed tables.
create table public.telegram_connections (
 user_id uuid primary key references auth.users(id) on delete cascade,
 connected boolean not null default false
);
do $$
declare t text;
begin
 foreach t in array array['profiles','devices','plants','measurements','root_images','ai_analyses','root_models','notifications','telegram_connections'] loop
  execute format('alter table public.%I enable row level security',t);
  if t='profiles' then
   execute 'create policy owner on public.profiles to authenticated using ((select auth.uid())=id) with check ((select auth.uid())=id)';
  else
   execute format('create policy owner on public.%I to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id)',t);
   if t<>'telegram_connections' then
    execute format('create index on public.%I(user_id)',t);
   end if;
  end if;
  execute format('revoke all on public.%I from anon',t);
  execute format('grant select,insert,update,delete on public.%I to authenticated',t);
 end loop;
end $$;
revoke insert,update,delete on public.telegram_connections from authenticated;
create index on public.measurements(device_id,user_id);
create index on public.measurements(plant_id,user_id);
create index on public.root_images(measurement_id,user_id);
create index on public.ai_analyses(measurement_id,user_id);
create index on public.root_models(measurement_id,user_id);
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('root-images','root-images',false,8388608,array['image/jpeg','image/png']);
create policy root_images_owner on storage.objects to authenticated
using(bucket_id='root-images' and (storage.foldername(name))[1]=(select auth.uid())::text)
with check(bucket_id='root-images' and (storage.foldername(name))[1]=(select auth.uid())::text);
