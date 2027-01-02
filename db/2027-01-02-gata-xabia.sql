-- Añade Gata de Gorgos y Xàbia (2-1-2027) a una base de datos que ya tenga db/esquema.sql.
-- Ejecutar una vez en el editor SQL de Neon. No borra ni cambia nada más.
insert into localidades (id, nombre) values
  ('gata-de-gorgos', 'Gata de Gorgos'), ('xabia', 'Xàbia')
on conflict (id) do nothing;
