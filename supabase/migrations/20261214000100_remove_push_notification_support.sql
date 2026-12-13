drop function if exists public.register_lunch_push_token(text, text);
drop function if exists public.remove_lunch_push_token(text);
drop table if exists public.lunch_push_tokens;

notify pgrst, 'reload schema';
