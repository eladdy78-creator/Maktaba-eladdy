-- ============================================================
-- مكتبة العدي - تحديث 3
-- نظام صلاحيات متدرج + حماية قوية + سجل عمليات
--   customer (عميل) < accountant (مسيّر) < manager (مدير) < admin (مشرف عام)
-- نفّذه مرة واحدة في SQL Editor ثم Run
-- ============================================================

-- ---------- 1) أعمدة جديدة في الحسابات ----------
alter table public.profiles add column if not exists email text;
alter table public.profiles add column if not exists active boolean not null default true;
update public.profiles p set email = u.email from auth.users u where u.id = p.id and p.email is null;

alter table public.products add column if not exists old_price numeric(10,2);

-- ---------- 2) الأدوار المسموحة ----------
alter table public.profiles drop constraint if exists profiles_role_check;
alter table public.profiles add constraint profiles_role_check
  check (role in ('customer','accountant','manager','admin'));

-- ---------- 3) كل مسجَّل جديد يبدأ دائماً كعميل ----------
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, full_name, phone, email)
  values (new.id,
          coalesce(new.raw_user_meta_data->>'full_name',''),
          coalesce(new.raw_user_meta_data->>'phone',''),
          new.email);
  return new;
end $$;

-- ---------- 4) دوال الصلاحيات (الحساب الموقوف يفقد كل صلاحياته) ----------
create or replace function public.my_active()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select active from public.profiles where id = auth.uid()), true)
$$;

create or replace function public.my_role()
returns text language sql stable security definer set search_path = public as $$
  select case when active then role else 'suspended' end
  from public.profiles where id = auth.uid()
$$;

create or replace function public.is_staff()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(public.my_role() in ('accountant','manager','admin'), false)
$$;

create or replace function public.is_manager()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(public.my_role() in ('manager','admin'), false)
$$;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(public.my_role() = 'admin', false)
$$;

create or replace function public.actor_name()
returns text language sql stable security definer set search_path = public as $$
  select coalesce(nullif(full_name,''), email) from public.profiles where id = auth.uid()
$$;

grant execute on function public.my_active()  to anon, authenticated;
grant execute on function public.my_role()    to anon, authenticated;
grant execute on function public.is_staff()   to anon, authenticated;
grant execute on function public.is_manager() to anon, authenticated;
grant execute on function public.is_admin()   to anon, authenticated;
grant execute on function public.actor_name() to authenticated;

-- ---------- 5) سجل العمليات ----------
create table if not exists public.audit_log (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  actor uuid,
  actor_name text,
  action text not null,
  table_name text,
  record_id text,
  details jsonb not null default '{}'::jsonb
);
alter table public.audit_log enable row level security;
drop policy if exists "audit: admin read" on public.audit_log;
create policy "audit: admin read" on public.audit_log
  for select using (public.is_admin());
revoke all on public.audit_log from anon, authenticated;
grant select on public.audit_log to authenticated;

create or replace function public.log_change()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  j jsonb;
  o jsonb := '{}'::jsonb;
  d jsonb := '{}'::jsonb;
begin
  if TG_OP = 'DELETE' then j := to_jsonb(OLD); else j := to_jsonb(NEW); end if;
  if TG_OP = 'UPDATE' then o := to_jsonb(OLD); end if;

  if TG_TABLE_NAME = 'products' then
    d := jsonb_build_object('name', j->>'name_ar');
    if TG_OP = 'UPDATE' then
      d := d || jsonb_build_object('price', (o->>'price') || ' -> ' || (j->>'price'));
      if (o->>'old_price') is distinct from (j->>'old_price') then
        d := d || jsonb_build_object('old_price', coalesce(o->>'old_price','-') || ' -> ' || coalesce(j->>'old_price','-'));
      end if;
    else
      d := d || jsonb_build_object('price', j->>'price');
    end if;
  elsif TG_TABLE_NAME = 'transactions' then
    d := jsonb_build_object('type', j->>'type', 'amount', j->>'amount', 'desc', j->>'description');
  elsif TG_TABLE_NAME = 'orders' then
    d := jsonb_build_object('total', j->>'total', 'status', coalesce(o->>'status','') || ' -> ' || (j->>'status'));
  elsif TG_TABLE_NAME = 'customers' then
    d := jsonb_build_object('name', j->>'name');
  end if;

  insert into public.audit_log(actor, actor_name, action, table_name, record_id, details)
  values (auth.uid(), public.actor_name(), lower(TG_OP), TG_TABLE_NAME, j->>'id', d);

  if TG_OP = 'DELETE' then return OLD; else return NEW; end if;
end $$;

drop trigger if exists audit_products_ins_del on public.products;
create trigger audit_products_ins_del
  after insert or delete on public.products
  for each row execute function public.log_change();

drop trigger if exists audit_products_upd on public.products;
create trigger audit_products_upd
  after update on public.products
  for each row
  when (old.price is distinct from new.price or old.old_price is distinct from new.old_price)
  execute function public.log_change();

drop trigger if exists audit_transactions on public.transactions;
create trigger audit_transactions
  after insert or update or delete on public.transactions
  for each row execute function public.log_change();

drop trigger if exists audit_orders_status on public.orders;
create trigger audit_orders_status
  after update on public.orders
  for each row
  when (old.status is distinct from new.status)
  execute function public.log_change();

drop trigger if exists audit_customers_delete on public.customers;
create trigger audit_customers_delete
  after delete on public.customers
  for each row execute function public.log_change();

-- ---------- 6) إدارة الحسابات: فقط المشرف العام وعبر دوال محمية ----------
drop policy if exists "profiles: read own or staff" on public.profiles;
drop policy if exists "profiles: update own (no role change)" on public.profiles;
drop policy if exists "profiles: admin update all" on public.profiles;
drop policy if exists "profiles: read own or admin" on public.profiles;
drop policy if exists "profiles: update own basic" on public.profiles;

create policy "profiles: read own or admin" on public.profiles
  for select using (id = auth.uid() or public.is_admin());
create policy "profiles: update own basic" on public.profiles
  for update using (id = auth.uid()) with check (id = auth.uid());

-- لا أحد (حتى لو حاول) يستطيع تغيير الدور أو التفعيل مباشرة: فقط الاسم والهاتف
revoke insert, update, delete on public.profiles from authenticated;
grant update (full_name, phone) on public.profiles to authenticated;

create or replace function public.admin_set_role(p_user uuid, p_role text)
returns void language plpgsql security definer set search_path = public as $$
declare
  old_role text;
  tgt_email text;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if p_role not in ('customer','accountant','manager','admin') then raise exception 'bad role'; end if;
  if p_user = auth.uid() then raise exception 'cannot change own role'; end if;
  select role, email into old_role, tgt_email from public.profiles where id = p_user;
  if not found then raise exception 'user not found'; end if;
  update public.profiles set role = p_role where id = p_user;
  insert into public.audit_log(actor, actor_name, action, table_name, record_id, details)
  values (auth.uid(), public.actor_name(), 'role_change', 'profiles', p_user::text,
          jsonb_build_object('user', tgt_email, 'role', old_role || ' -> ' || p_role));
end $$;

create or replace function public.admin_set_active(p_user uuid, p_active boolean)
returns void language plpgsql security definer set search_path = public as $$
declare
  tgt_email text;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if p_user = auth.uid() then raise exception 'cannot suspend yourself'; end if;
  select email into tgt_email from public.profiles where id = p_user;
  if not found then raise exception 'user not found'; end if;
  update public.profiles set active = p_active where id = p_user;
  insert into public.audit_log(actor, actor_name, action, table_name, record_id, details)
  values (auth.uid(), public.actor_name(), 'account_status', 'profiles', p_user::text,
          jsonb_build_object('user', tgt_email, 'active', p_active));
end $$;

revoke all on function public.admin_set_role(uuid, text) from public, anon;
revoke all on function public.admin_set_active(uuid, boolean) from public, anon;
grant execute on function public.admin_set_role(uuid, text) to authenticated;
grant execute on function public.admin_set_active(uuid, boolean) to authenticated;

-- ---------- 7) المنتجات والصور: المدير فما فوق فقط ----------
drop policy if exists "products: staff write" on public.products;
drop policy if exists "products: manager write" on public.products;
create policy "products: manager write" on public.products
  for all using (public.is_manager()) with check (public.is_manager());

drop policy if exists "images: staff insert" on storage.objects;
drop policy if exists "images: staff update" on storage.objects;
drop policy if exists "images: staff delete" on storage.objects;
drop policy if exists "images: manager insert" on storage.objects;
drop policy if exists "images: manager update" on storage.objects;
drop policy if exists "images: manager delete" on storage.objects;
create policy "images: manager insert" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'product-images' and public.is_manager());
create policy "images: manager update" on storage.objects
  for update to authenticated
  using (bucket_id = 'product-images' and public.is_manager());
create policy "images: manager delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'product-images' and public.is_manager());

-- ---------- 8) السجلات المالية: الإضافة للفريق، والتعديل/الحذف للمشرف فقط ----------
drop policy if exists "transactions: staff only" on public.transactions;
drop policy if exists "transactions: staff read" on public.transactions;
drop policy if exists "transactions: staff insert" on public.transactions;
drop policy if exists "transactions: admin update" on public.transactions;
drop policy if exists "transactions: admin delete" on public.transactions;
create policy "transactions: staff read" on public.transactions
  for select using (public.is_staff());
create policy "transactions: staff insert" on public.transactions
  for insert with check (public.is_staff());
create policy "transactions: admin update" on public.transactions
  for update using (public.is_admin()) with check (public.is_admin());
create policy "transactions: admin delete" on public.transactions
  for delete using (public.is_admin());

-- ---------- 9) إتمام الطلب: يرفض الحسابات الموقوفة ----------
create or replace function public.place_order(
  p_items jsonb,
  p_payment text default 'cod',
  p_customer uuid default null,
  p_note text default ''
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_order uuid;
  v_total numeric := 0;
  it jsonb;
  prod public.products%rowtype;
  v_qty int;
begin
  if auth.uid() is null then raise exception 'login required'; end if;
  if not public.my_active() then raise exception 'account suspended'; end if;
  if p_payment not in ('cod','cash','debt') then raise exception 'bad payment method'; end if;
  if p_payment in ('cash','debt') and not public.is_staff() then
    raise exception 'not allowed';
  end if;
  if p_payment = 'debt' and p_customer is null then
    raise exception 'customer required for debt';
  end if;
  if jsonb_array_length(p_items) = 0 then raise exception 'empty cart'; end if;

  insert into public.orders(user_id, customer_id, payment_method, note, total)
  values (auth.uid(), p_customer, p_payment, coalesce(p_note,''), 0)
  returning id into v_order;

  for it in select * from jsonb_array_elements(p_items) loop
    v_qty := (it->>'qty')::int;
    if v_qty is null or v_qty <= 0 then raise exception 'bad quantity'; end if;

    select * into prod from public.products
      where id = (it->>'product_id')::uuid for update;
    if not found or not prod.available then raise exception 'product unavailable'; end if;
    if prod.stock < v_qty then raise exception 'insufficient stock: %', prod.name_ar; end if;

    update public.products set stock = stock - v_qty where id = prod.id;
    insert into public.order_items(order_id, product_id, name, price, qty)
      values (v_order, prod.id, prod.name_ar, prod.price, v_qty);
    v_total := v_total + prod.price * v_qty;
  end loop;

  update public.orders set total = v_total where id = v_order;

  if p_payment = 'debt' then
    update public.customers set debt = debt + v_total where id = p_customer;
  elsif p_payment = 'cash' then
    insert into public.transactions(type, cat, description, amount, created_by)
    values ('income', 'مبيعات', 'بيع من المتجر', v_total, auth.uid());
  end if;

  return v_order;
end $$;

revoke all on function public.place_order(jsonb, text, uuid, text) from public, anon;
grant execute on function public.place_order(jsonb, text, uuid, text) to authenticated;

-- ============================================================
-- تحقق: يجب أن ترى بريدك بجانب admin
--   select email, role, active from public.profiles;
-- ============================================================
