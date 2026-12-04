-- Run this if you already ran schema.sql before the privileges section existed.
grant usage on schema public to authenticated;
grant select, insert, update, delete
  on public.profiles, public.destinations, public.activities
  to authenticated;
