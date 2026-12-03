-- 8.5.3.1목: 로그인한 사람이 "자기 항목만" 보고 고치게 바꾸는 단계.
-- 8.4.3.1목에서 만든 "모두 허용" 정책을 걷어내고, auth.uid()로 주인을 가린다.

-- 1) 주인을 적는 칸. 넣을 때 값을 주지 않으면 지금 로그인한 사람의 id가 들어간다.
--    트리거를 따로 쓰지 않고 default auth.uid()만으로 처리한다.
alter table public.shop_items
  add column if not exists user_id uuid default auth.uid()
    references auth.users (id) on delete cascade;

-- 2) "모두 허용" 정책을 걷어낸다.
drop policy if exists "모두 조회" on public.shop_items;
drop policy if exists "모두 추가" on public.shop_items;
drop policy if exists "모두 수정" on public.shop_items;
drop policy if exists "모두 삭제" on public.shop_items;

-- 3) 자기 항목만 허용하는 정책.
--    using  : 이미 있는 행을 건드릴 수 있는지 (조회/수정/삭제)
--    with check : 새로 생기거나 바뀐 행이 남아도 되는지 (추가/수정)
drop policy if exists "자기 항목만 조회" on public.shop_items;
drop policy if exists "자기 항목만 추가" on public.shop_items;
drop policy if exists "자기 항목만 수정" on public.shop_items;
drop policy if exists "자기 항목만 삭제" on public.shop_items;

create policy "자기 항목만 조회" on public.shop_items
  for select to authenticated
  using (user_id = auth.uid());

create policy "자기 항목만 추가" on public.shop_items
  for insert to authenticated
  with check (user_id = auth.uid());

create policy "자기 항목만 수정" on public.shop_items
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create policy "자기 항목만 삭제" on public.shop_items
  for delete to authenticated
  using (user_id = auth.uid());

-- 4) 표 권한(grant)은 그대로 둔다. 권한을 거두면 RLS가 아니라 권한에서 먼저 막혀
--    "정책이 막았다"는 것을 확인할 수 없게 된다.
--    (8.4.3.1목에서 anon, authenticated에게 준 select/insert/update/delete를 유지)
