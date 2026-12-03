-- 8.4.3.1목: 쇼핑 리스트를 브라우저 대신 DB에 저장하기 위한 표와 정책
-- 이 단계는 로그인이 없으므로 "모두 허용" 정책으로 시작한다(8.5.3.1목에서 자기 항목만으로 바꾼다).

-- 1) 표 만들기
create table if not exists public.shop_items (
  id         uuid        primary key default gen_random_uuid(),
  text       text        not null,
  done       boolean     not null default false,
  created_at timestamptz not null default now()
);

-- 2) 행 단위 보안(RLS) 켜기
alter table public.shop_items enable row level security;

-- 3) 지금 단계의 정책: 로그인 없이 누구나 조회/추가/수정/삭제
drop policy if exists "모두 조회" on public.shop_items;
drop policy if exists "모두 추가" on public.shop_items;
drop policy if exists "모두 수정" on public.shop_items;
drop policy if exists "모두 삭제" on public.shop_items;

create policy "모두 조회" on public.shop_items for select using (true);
create policy "모두 추가" on public.shop_items for insert with check (true);
create policy "모두 수정" on public.shop_items for update using (true) with check (true);
create policy "모두 삭제" on public.shop_items for delete using (true);

-- 4) 공개 키로 들어온 요청(anon, authenticated)이 이 표에 요청할 수 있게 표 권한 부여
--    프로젝트의 "Grant API access to new tables automatically"가 꺼져 있어 직접 부여한다.
grant select, insert, update, delete on public.shop_items to anon, authenticated;

-- 5) 실시간 구독 대상에 넣기
alter publication supabase_realtime add table public.shop_items;
