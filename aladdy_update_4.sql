-- ============================================================
-- مكتبة العدي - تحديث 4: عدد المبيعات لكل منتج (+8K مبيع)
-- نفّذه مرة واحدة في SQL Editor ثم Run
-- ============================================================

alter table public.products add column if not exists sold int not null default 0;

-- احسب المبيعات السابقة (بدون الطلبات الملغاة أو المرتجعة)
update public.products p
set sold = coalesce((
  select sum(oi.qty)
  from public.order_items oi
  join public.orders o on o.id = oi.order_id
  where oi.product_id = p.id and o.status not in ('cancelled','returned')
), 0);

-- كل طلب جديد يزيد المبيعات تلقائياً
create or replace function public.bump_sold()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  update public.products set sold = sold + new.qty where id = new.product_id;
  return new;
end $$;

drop trigger if exists trg_bump_sold on public.order_items;
create trigger trg_bump_sold
  after insert on public.order_items
  for each row execute function public.bump_sold();

-- الإلغاء أو الإرجاع ينقص المبيعات
create or replace function public.unbump_sold()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status in ('cancelled','returned') and old.status not in ('cancelled','returned') then
    update public.products p
       set sold = greatest(p.sold - oi.qty, 0)
      from public.order_items oi
     where oi.order_id = new.id and oi.product_id = p.id;
  end if;
  return new;
end $$;

drop trigger if exists trg_unbump_sold on public.orders;
create trigger trg_unbump_sold
  after update of status on public.orders
  for each row
  when (old.status is distinct from new.status)
  execute function public.unbump_sold();

-- تحقق:  select name_ar, sold from public.products order by sold desc;
