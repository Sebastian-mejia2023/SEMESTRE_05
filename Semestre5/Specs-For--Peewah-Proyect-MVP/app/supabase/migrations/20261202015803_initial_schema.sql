-- Initial database schema for Peewah Event Recommender
-- Source of truth: docs/modelo.md (v0.1.1)
-- Naming convention: AGENTS.md (plural English snake_case tables, English snake_case columns)

-- 1. organizations (organizaciones)
create table organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null
);

grant select, insert, update, delete on organizations
  to anon, authenticated;

-- 2. members (miembros)
create table members (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id) on delete cascade,
  user_id uuid not null unique,
  name text not null,
  role text not null check (role in ('administrator', 'collaborator'))
);

grant select, insert, update, delete on members
  to anon, authenticated;

create index members_organization_id_idx on members (organization_id);

-- 3. categories (categorias)
create table categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique
);

grant select, insert, update, delete on categories
  to anon, authenticated;

-- 4. events (eventos)
create table events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid references organizations(id) on delete cascade,
  category_id uuid not null references categories(id) on delete restrict,
  base_event_id uuid references events(id) on delete set null,
  name text not null,
  modality text not null check (modality in ('in_person', 'virtual', 'hybrid')),
  estimated_size integer not null check (estimated_size > 0),
  event_date date,
  status text not null default 'configuring' check (status in ('configuring', 'configured')),
  is_typical boolean not null default false,
  created_by uuid references members(id) on delete set null,
  created_at timestamptz not null default now(),
  check (
    (is_typical and organization_id is null)
    or (not is_typical and organization_id is not null and event_date is not null)
  )
);

grant select, insert, update, delete on events
  to anon, authenticated;

create index events_organization_id_idx on events (organization_id);
create index events_category_id_idx on events (category_id);
create index events_base_event_id_idx on events (base_event_id);
create unique index events_one_typical_per_category_idx
  on events (category_id)
  where is_typical = true;

-- 5. form_fields (campos_formulario)
create table form_fields (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references events(id) on delete cascade,
  name text not null,
  is_required boolean not null default false,
  sort_order integer not null check (sort_order >= 0)
);

grant select, insert, update, delete on form_fields
  to anon, authenticated;

create index form_fields_event_id_idx on form_fields (event_id);

-- 6. activities (actividades)
create table activities (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references events(id) on delete cascade,
  name text not null,
  relative_day integer not null default 0,
  activity_time time not null
);

grant select, insert, update, delete on activities
  to anon, authenticated;

create index activities_event_id_idx on activities (event_id);

-- 7. tasks (tareas)
create table tasks (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references events(id) on delete cascade,
  name text not null,
  responsible_id uuid references members(id) on delete set null,
  days_before_due integer not null check (days_before_due >= 0)
);

grant select, insert, update, delete on tasks
  to anon, authenticated;

create index tasks_event_id_idx on tasks (event_id);
create index tasks_responsible_id_idx on tasks (responsible_id);

-- 8. registrations (inscripciones)
create table registrations (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references events(id) on delete cascade,
  attendee_name text not null,
  email text not null,
  registered_at timestamptz not null default now()
);

grant select, insert, update, delete on registrations
  to anon, authenticated;

create index registrations_event_id_idx on registrations (event_id);

-- 9. responses (respuestas)
create table responses (
  id uuid primary key default gen_random_uuid(),
  registration_id uuid not null references registrations(id) on delete cascade,
  field_id uuid not null references form_fields(id) on delete cascade,
  value text,
  unique (registration_id, field_id)
);

grant select, insert, update, delete on responses
  to anon, authenticated;

create index responses_field_id_idx on responses (field_id);

-- 10. recommendations (recomendaciones)
create table recommendations (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null unique references events(id) on delete cascade,
  generated_at timestamptz not null default now()
);

grant select, insert, update, delete on recommendations
  to anon, authenticated;

-- 11. recommendation_blocks (bloques_recomendacion)
create table recommendation_blocks (
  id uuid primary key default gen_random_uuid(),
  recommendation_id uuid not null references recommendations(id) on delete cascade,
  type text not null check (type in ('form', 'schedule', 'tasks')),
  suggested_content text not null,
  decision text not null default 'pending' check (decision in ('pending', 'accepted', 'edited', 'rejected')),
  final_content text,
  decided_by uuid references members(id) on delete set null,
  decided_at timestamptz,
  unique (recommendation_id, type)
);

grant select, insert, update, delete on recommendation_blocks
  to anon, authenticated;

create index recommendation_blocks_decided_by_idx on recommendation_blocks (decided_by);

-- 12. block_origins (bloques_origen)
create table block_origins (
  id uuid primary key default gen_random_uuid(),
  block_id uuid not null references recommendation_blocks(id) on delete cascade,
  event_id uuid not null references events(id) on delete cascade,
  unique (block_id, event_id)
);

grant select, insert, update, delete on block_origins
  to anon, authenticated;

create index block_origins_event_id_idx on block_origins (event_id);

-- 13. suggested_dates (fechas_sugeridas)
create table suggested_dates (
  id uuid primary key default gen_random_uuid(),
  recommendation_id uuid not null references recommendations(id) on delete cascade,
  type text not null check (type in ('opening', 'reminder')),
  suggested_days_before integer not null check (suggested_days_before >= 0),
  decision text not null default 'pending' check (decision in ('pending', 'accepted', 'edited', 'rejected')),
  final_days_before integer check (final_days_before >= 0)
);

grant select, insert, update, delete on suggested_dates
  to anon, authenticated;

create index suggested_dates_recommendation_id_idx on suggested_dates (recommendation_id);

-- 14. reminder_sends (envios_recordatorio)
create table reminder_sends (
  id uuid primary key default gen_random_uuid(),
  suggested_date_id uuid not null unique references suggested_dates(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending', 'sent', 'no_recipients')),
  emails_sent integer not null default 0 check (emails_sent >= 0),
  emails_failed integer not null default 0 check (emails_failed >= 0),
  sent_at timestamptz
);

grant select, insert, update, delete on reminder_sends
  to anon, authenticated;
