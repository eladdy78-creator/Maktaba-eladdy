-- ============================================================
-- مكتبة العدي - تحديث 2 (نفّذه مرة واحدة في SQL Editor)
-- 1) إصلاح خطأ: permission denied for table ...
--    (مشاريع Supabase الجديدة لا تمنح صلاحيات الجداول تلقائياً)
-- 2) إضافة عمود "السعر قبل الخصم" لعرض نسبة التخفيض
-- ============================================================

-- صلاحيات الاستخدام
grant usage on schema public to anon, authenticated;

-- الزائر (بدون حساب): يقرأ المنتجات والإعدادات فقط
grant select on public.app_settings to anon;
grant select on public.products to anon;

-- المستخدم المسجَّل: الحماية الفعلية تتم عبر قواعد RLS الموجودة
grant select, insert, update, delete on all tables in schema public to authenticated;

-- الدوال المستعملة داخل قواعد الحماية
grant execute on function public.my_role()  to anon, authenticated;
grant execute on function public.is_staff() to anon, authenticated;
grant execute on function public.is_admin() to anon, authenticated;
grant execute on function public.place_order(jsonb, text, uuid, text) to authenticated;

-- السعر قبل الخصم (اختياري لكل منتج)
alter table public.products
  add column if not exists old_price numeric(10,2)
  check (old_price is null or old_price >= 0);
