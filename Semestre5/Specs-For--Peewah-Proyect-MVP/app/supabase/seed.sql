-- Datos de referencia de Peewah.
-- Se puede correr varias veces: no duplica filas.

-- 1. Tipos de evento de F-03. El texto debe ser igual a EventCategory.label
-- en lib/models/event.dart, porque la app busca la categoría por nombre.
insert into categories (name) values
  ('Congreso'),
  ('Feria'),
  ('Seminario'),
  ('Taller')
on conflict (name) do nothing;

-- 2. Evento típico de cada categoría (sin organización). F-04 lo usa cuando
-- la organización todavía no tiene eventos similares.
do $$
declare
  c record;
  e uuid;
begin
  for c in select id, name from categories loop
    if exists (select 1 from events where category_id = c.id and is_typical) then
      continue;
    end if;

    insert into events (category_id, name, modality, estimated_size, status, is_typical)
    values (c.id, 'Configuración típica de ' || lower(c.name), 'in_person', 100, 'configured', true)
    returning id into e;

    insert into form_fields (event_id, name, is_required, sort_order) values
      (e, 'Nombre completo', true, 0),
      (e, 'Correo electrónico', true, 1),
      (e, 'Institución', false, 2),
      (e, 'Cargo', false, 3);

    insert into activities (event_id, name, relative_day, activity_time) values
      (e, 'Registro y apertura', 0, '08:00'),
      (e, 'Conferencia principal', 0, '09:00'),
      (e, 'Almuerzo y actividades de la tarde', 0, '12:30'),
      (e, 'Cierre', 0, '17:00');

    insert into tasks (event_id, name, responsible_id, days_before_due) values
      (e, 'Confirmar conferencistas', null, 30),
      (e, 'Publicar agenda', null, 21),
      (e, 'Abrir inscripciones', null, 14),
      (e, 'Enviar recordatorios', null, 7);
  end loop;
end
$$;

-- 2b. Curva típica de fechas de cada categoría (F-05): apertura 30 días antes
-- y recordatorios 14, 7 y 1 día antes. Se guarda como la recomendación del
-- evento típico, así las fechas salen de la base y no del código (AD-08).
do $$
declare
  t record;
  r uuid;
begin
  for t in select id from events where is_typical loop
    if exists (select 1 from recommendations where event_id = t.id) then
      continue;
    end if;

    insert into recommendations (event_id) values (t.id) returning id into r;

    insert into suggested_dates (
      recommendation_id, type, suggested_days_before, decision, final_days_before
    )
    values
      (r, 'opening', 30, 'accepted', 30),
      (r, 'reminder', 14, 'accepted', 14),
      (r, 'reminder', 7, 'accepted', 7),
      (r, 'reminder', 1, 'accepted', 1);
  end loop;
end
$$;

-- 3. Historial de ejemplo para la primera organización (RNF-05): tres eventos
-- con dos ediciones cada uno. Cada edición 2025 sale de la de 2024, con el
-- formulario editado, y cada edición 2024 sale del evento típico.
-- Si todavía no hay organización (nadie se ha registrado), se omite.
do $$
declare
  org uuid;
  mem uuid;
  ed record;
  cat uuid;
  src uuid;
  e uuid;
  r uuid;
  form_items jsonb;
  prev_form jsonb;
  schedule_items jsonb;
  task_items jsonb;
begin
  select id into org from organizations order by name limit 1;
  if org is null then
    raise notice 'No hay organizaciones: se omite el historial de ejemplo.';
    return;
  end if;

  select id into mem from members
  where organization_id = org
  order by (role = 'administrator') desc
  limit 1;

  for ed in
    select * from (values
      ('Congreso Internacional de Tecnología', 'Congreso', 'in_person', 300, 2024, date '2024-10-15', 120),
      ('Feria de Emprendimiento', 'Feria', 'in_person', 500, 2024, date '2024-05-21', 200),
      ('Taller de Flutter', 'Taller', 'virtual', 40, 2024, date '2024-08-13', 30),
      ('Congreso Internacional de Tecnología', 'Congreso', 'in_person', 350, 2025, date '2025-10-14', 160),
      ('Feria de Emprendimiento', 'Feria', 'in_person', 550, 2025, date '2025-05-20', 240),
      ('Taller de Flutter', 'Taller', 'virtual', 45, 2025, date '2025-08-12', 36)
    ) as t(family, category, modality, size, edition_year, event_date, registered)
    order by edition_year, family
  loop
    if exists (
      select 1 from events
      where organization_id = org and name = ed.family || ' ' || ed.edition_year
    ) then
      continue;
    end if;

    select id into cat from categories where name = ed.category;

    -- De dónde sale la configuración: la edición anterior o, la primera
    -- vez, el evento típico de la categoría.
    select id into src from events
    where organization_id = org and name = ed.family || ' ' || (ed.edition_year - 1);
    if src is null then
      select id into src from events where category_id = cat and is_typical;
    end if;

    insert into events (
      organization_id, category_id, base_event_id, name, modality,
      estimated_size, event_date, status, created_by
    )
    values (
      org, cat,
      (select id from events
       where organization_id = org and name = ed.family || ' ' || (ed.edition_year - 1)),
      ed.family || ' ' || ed.edition_year, ed.modality,
      ed.size, ed.event_date, 'configured', mem
    )
    returning id into e;

    insert into form_fields (event_id, name, is_required, sort_order)
      select e, name, is_required, sort_order from form_fields where event_id = src;
    insert into activities (event_id, name, relative_day, activity_time)
      select e, name, relative_day, activity_time from activities where event_id = src;
    insert into tasks (event_id, name, responsible_id, days_before_due)
      select e, name, mem, days_before_due from tasks where event_id = src;

    -- En 2025 se agregó un campo al formulario.
    if ed.edition_year = 2025 then
      insert into form_fields (event_id, name, is_required, sort_order)
      values (e, 'Teléfono', false, (select count(*) from form_fields where event_id = e));
    end if;

    select jsonb_agg(
      name || case when is_required then ' (obligatorio)' else ' (opcional)' end
      order by sort_order
    ) into form_items from form_fields where event_id = e;
    select jsonb_agg(
      name || case when is_required then ' (obligatorio)' else ' (opcional)' end
      order by sort_order
    ) into prev_form from form_fields where event_id = src;
    select jsonb_agg(name order by relative_day, activity_time)
      into schedule_items from activities where event_id = e;
    select jsonb_agg(name order by days_before_due desc)
      into task_items from tasks where event_id = e;

    insert into recommendations (event_id) values (e) returning id into r;

    insert into recommendation_blocks (
      recommendation_id, type, suggested_content, decision, final_content,
      decided_by, decided_at
    )
    values
      (r, 'form', coalesce(prev_form, '[]'::jsonb)::text,
       case when ed.edition_year = 2025 then 'edited' else 'accepted' end,
       coalesce(form_items, '[]'::jsonb)::text, mem, now()),
      (r, 'schedule', coalesce(schedule_items, '[]'::jsonb)::text,
       'accepted', coalesce(schedule_items, '[]'::jsonb)::text, mem, now()),
      (r, 'tasks', coalesce(task_items, '[]'::jsonb)::text,
       'accepted', coalesce(task_items, '[]'::jsonb)::text, mem, now());

    if src is not null then
      insert into block_origins (block_id, event_id)
        select id, src from recommendation_blocks where recommendation_id = r;
    end if;

    insert into suggested_dates (
      recommendation_id, type, suggested_days_before, decision, final_days_before
    )
    values
      (r, 'opening', 30,
       case when ed.edition_year = 2025 then 'edited' else 'accepted' end,
       case when ed.edition_year = 2025 then 21 else 30 end),
      (r, 'reminder', 14, 'accepted', 14),
      (r, 'reminder', 7, 'accepted', 7),
      (r, 'reminder', 1, 'accepted', 1);

    insert into registrations (event_id, attendee_name, email)
      select e, 'Asistente ' || g, 'asistente' || g || '@example.com'
      from generate_series(1, ed.registered) as g;
  end loop;
end
$$;
