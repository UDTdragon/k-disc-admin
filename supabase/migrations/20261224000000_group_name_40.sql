-- 그룹 이름 길이 제한을 20자 → 40자로 늘림 ("2026 하반기 신입 점포관리자 입문 과정 A반"처럼 긴 이름)
-- 저장된 데이터는 바꾸지 않는다. 여러 번 실행해도 결과가 같다.
alter table public.groups drop constraint if exists groups_name_check;
alter table public.groups add  constraint groups_name_check check (char_length(name) between 1 and 40);
