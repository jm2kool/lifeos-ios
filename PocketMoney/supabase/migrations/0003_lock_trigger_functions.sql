-- trigger functions are never called through the API
revoke all on function public.only_one_user() from public, anon, authenticated;
revoke all on function public.seed_categories() from public, anon, authenticated;
revoke all on function public.touch_updated_at() from public, anon, authenticated;
