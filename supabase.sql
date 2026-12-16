-- Run once in Supabase SQL Editor. Public scores are intentionally client-reported, not anti-cheat certified.
create table if not exists public.chrono_progress (
 user_id uuid primary key references auth.users(id) on delete cascade,
 progress jsonb not null default '{}'::jsonb,
 updated_at timestamptz not null default now()
);
alter table public.chrono_progress enable row level security;
create policy "private progress read" on public.chrono_progress for select to authenticated using (auth.uid()=user_id);
create policy "private progress insert" on public.chrono_progress for insert to authenticated with check (auth.uid()=user_id);
create policy "private progress update" on public.chrono_progress for update to authenticated using (auth.uid()=user_id) with check (auth.uid()=user_id);
grant select,insert,update on public.chrono_progress to authenticated;
revoke all on public.chrono_progress from anon;
create table if not exists public.chrono_scores (
 user_id uuid primary key references auth.users(id) on delete cascade,
 nick text not null check (char_length(nick) between 2 and 24),
 score integer not null check (score between 0 and 20000000),
 levels integer not null check (levels between 0 and 22),
 seconds integer not null check (seconds>=0)
);
alter table public.chrono_scores enable row level security;
create policy "authenticated scoreboard read" on public.chrono_scores for select to authenticated using (true);
revoke all on public.chrono_scores from anon,authenticated;
grant select(nick,score,levels,seconds) on public.chrono_scores to authenticated;
create or replace function public.chrono_submit_score(p_nick text,p_score integer,p_levels integer,p_seconds integer)
returns void language plpgsql security definer set search_path = '' as $$
begin
 if auth.uid() is null then raise exception 'Login required'; end if;
 insert into public.chrono_scores as s(user_id,nick,score,levels,seconds)
 values(auth.uid(),p_nick,p_score,p_levels,p_seconds)
 on conflict(user_id) do update set nick=excluded.nick,score=excluded.score,levels=excluded.levels,seconds=excluded.seconds
 where (excluded.score,excluded.levels,-excluded.seconds)>(s.score,s.levels,-s.seconds);
end; $$;
revoke all on function public.chrono_submit_score(text,integer,integer,integer) from public,anon;
grant execute on function public.chrono_submit_score(text,integer,integer,integer) to authenticated;
