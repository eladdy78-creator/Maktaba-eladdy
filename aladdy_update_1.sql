-- ============================================================
-- مكتبة العدي - تحديث 1 (نفّذه مرة واحدة في SQL Editor)
-- 1) إرجاع المخزون عند إلغاء/إرجاع الطلب
-- 2) تسجيل مدخول الطلبات (الدفع عند الاستلام) عند التسليم
-- 3) فهارس لتسريع الاستعلامات
-- ============================================================

create or replace function public.order_status_effects()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  was_closed boolean;
  is_closed boolean;
begin
  if new.status = old.status then return new; end if;

  was_closed := old.status in ('cancelled','returned');
  is_closed  := new.status in ('cancelled','returned');

  -- لا يمكن إعادة فتح طلب ملغى أو مرتجع
  if was_closed and not is_closed then
    raise exception 'order already closed';
  end if;

  -- عند الإلغاء أو الإرجاع: أعد المخزون وصحّح الدين والحسابات
  if is_closed and not was_closed then
    update public.products p
       set stock = p.stock + oi.qty
      from public.order_items oi
     where oi.order_id = new.id and oi.product_id = p.id;

    if new.payment_method = 'debt' and new.customer_id is not null then
      update public.customers
         set debt = greatest(debt - new.total, 0)
       where id = new.customer_id;
    end if;

    if new.payment_method = 'cash'
       or (new.payment_method = 'cod' and old.status = 'delivered') then
      insert into public.transactions(type, cat, description, amount)
      values ('expense', 'مرتجع', 'إلغاء أو إرجاع طلب', new.total);
    end if;
  end if;

  -- طلب الدفع عند الاستلام: سجّل المدخول عند التسليم
  if new.status = 'delivered' and old.status <> 'delivered'
     and new.payment_method = 'cod' then
    insert into public.transactions(type, cat, description, amount)
    values ('income', 'مبيعات', 'طلب موصَّل (الدفع عند الاستلام)', new.total);
  end if;

  return new;
end $$;

drop trigger if exists trg_order_status on public.orders;
create trigger trg_order_status
  after update of status on public.orders
  for each row execute function public.order_status_effects();

create index if not exists idx_orders_user    on public.orders(user_id);
create index if not exists idx_orders_status  on public.orders(status);
create index if not exists idx_items_order    on public.order_items(order_id);
create index if not exists idx_tx_created     on public.transactions(created_at desc);
create index if not exists idx_products_cat   on public.products(cat);
