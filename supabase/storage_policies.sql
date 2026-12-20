-- =====================================================================
-- Supabase Storage policies for عبّر: الدخول من Firebase بس (Third-party auth)
--
-- ليش مش "to authenticated": توكن Firebase ما فيه claim اسمه role، فـ Supabase
-- بيشغّل الطلب بدور anon (حسب توثيق Supabase). تعيين role: authenticated بدّه
-- Cloud Functions أو Identity Platform، ومشروعنا على Spark (مجاني) بلا Functions.
-- الحل: السياسات على anon و authenticated، وبتفحص التوكن نفسه:
--   iss/aud = مشروع Firebase تبعنا (abber-245dd)، والحساب مش مجهول،
--   و sub (uid) = أول مجلد بالمسار.
-- طلب بلا توكن Firebase (بس المفتاح العام) ← firebase_uid() = null ← مرفوض.
--
-- بتنشغّل مرة وحدة: Supabase ← SQL Editor ← الصق ← Run.
-- السياسات القديمة (to authenticated) ما بتضر؛ فيك تحذفها بعدين من Storage ← Policies.
-- =====================================================================

-- uid تبع Firebase من التوكن، أو null (مش توكن مشروعنا / حساب مجهول / بلا توكن)
create or replace function public.firebase_uid()
returns text
language sql
stable
as $$
  select case
    when auth.jwt()->>'iss' = 'https://securetoken.google.com/abber-245dd'
     and auth.jwt()->>'aud' = 'abber-245dd'
     and coalesce(auth.jwt()->'firebase'->>'sign_in_provider', '') <> 'anonymous'
    then auth.jwt()->>'sub'
  end
$$;

-- الأدمن (لوحة الإدارة بتشوف مرفقات طلبات الدعم)
create or replace function public.firebase_is_admin()
returns boolean
language sql
stable
as $$
  select public.firebase_uid() = 'iuyhqQVHtFSIp6pLd2BacnlKQMi2'
$$;

-- ---------------------------------------------------------------------
-- avatars: {uid}/profile.jpg و {uid}/children/{childId}.jpg
-- القراءة: أي حساب مسجّل (الأخصائي بيشوف صورة الطفل، والأهل صورة الأخصائي)
-- الكتابة/الحذف: صاحب المجلد بس
-- ---------------------------------------------------------------------
drop policy if exists "abber avatars read" on storage.objects;
create policy "abber avatars read" on storage.objects
  for select to anon, authenticated
  using (bucket_id = 'avatars' and public.firebase_uid() is not null);

drop policy if exists "abber avatars insert" on storage.objects;
create policy "abber avatars insert" on storage.objects
  for insert to anon, authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = public.firebase_uid());

drop policy if exists "abber avatars update" on storage.objects;
create policy "abber avatars update" on storage.objects
  for update to anon, authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = public.firebase_uid())
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = public.firebase_uid());

drop policy if exists "abber avatars delete" on storage.objects;
create policy "abber avatars delete" on storage.objects
  for delete to anon, authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = public.firebase_uid());

-- ---------------------------------------------------------------------
-- support: {uid}/{requestId}.jpg
-- صاحب الطلب بيرفع ويقرأ ويحذف ملفاته، والأدمن بيقرأ الكل
-- ---------------------------------------------------------------------
drop policy if exists "abber support read" on storage.objects;
create policy "abber support read" on storage.objects
  for select to anon, authenticated
  using (bucket_id = 'support'
         and ((storage.foldername(name))[1] = public.firebase_uid() or public.firebase_is_admin()));

drop policy if exists "abber support insert" on storage.objects;
create policy "abber support insert" on storage.objects
  for insert to anon, authenticated
  with check (bucket_id = 'support' and (storage.foldername(name))[1] = public.firebase_uid());

drop policy if exists "abber support update" on storage.objects;
create policy "abber support update" on storage.objects
  for update to anon, authenticated
  using (bucket_id = 'support' and (storage.foldername(name))[1] = public.firebase_uid())
  with check (bucket_id = 'support' and (storage.foldername(name))[1] = public.firebase_uid());

drop policy if exists "abber support delete" on storage.objects;
create policy "abber support delete" on storage.objects
  for delete to anon, authenticated
  using (bucket_id = 'support' and (storage.foldername(name))[1] = public.firebase_uid());

-- ---------------------------------------------------------------------
-- notes: ملاحظات الفيديو (زي فيديو نوت الواتس) بين الطفل والأخصائي
--   المسار: {bookingId}/{uid تبع المرسل}-{ms}.mp4   (bookingId = {guardianUid}_{childId})
--   مين بيشوف: ولي الأمر والأخصائي تبع الحجز بس، وبس إذا ولي الأمر وافق.
--   الموافقة = صف بجدول video_note_access، ولي الأمر بيضيفه وبيمسحه من التطبيق
--   (الإطفاء بيمسح الفيديوهات أول وبعدين الصف ← الأخصائي ما عاد يشوف شي).
--   الفيديو بيختفي بعد 24 ساعة، والتطبيق بيحذفه (ما في Cloud Functions).
-- ---------------------------------------------------------------------

-- الـ bucket: خاص، لحد 15 ميغا، فيديو بس (30 ثانية بجودة منخفضة ≈ 1–4 ميغا)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('notes', 'notes', false, 15728640, array['video/mp4', 'video/quicktime'])
on conflict (id) do update
  set public = false, file_size_limit = 15728640, allowed_mime_types = array['video/mp4', 'video/quicktime'];

create table if not exists public.video_note_access (
  booking_id    text primary key,
  guardian_uid  text not null,
  therapist_uid text not null,
  created_at    timestamptz not null default now()
);
alter table public.video_note_access enable row level security;
grant select, insert, update, delete on public.video_note_access to anon, authenticated;

-- ولي الأمر بس بيضيف/بيعدّل/بيمسح صف حجزه (الحجز بيبلّش بـ uid تبعه)
drop policy if exists "abber video access guardian" on public.video_note_access;
create policy "abber video access guardian" on public.video_note_access
  for all to anon, authenticated
  using (guardian_uid = public.firebase_uid())
  with check (guardian_uid = public.firebase_uid()
              and split_part(booking_id, '_', 1) = public.firebase_uid());

-- الأخصائي بيقرأ صفوفه بس
drop policy if exists "abber video access therapist" on public.video_note_access;
create policy "abber video access therapist" on public.video_note_access
  for select to anon, authenticated
  using (therapist_uid = public.firebase_uid());

-- المستخدم الحالي طرف بهالحجز (ولي الأمر أو الأخصائي) وملاحظات الفيديو مفعّلة؟
create or replace function public.video_note_member(folder text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.video_note_access a
    where a.booking_id = folder
      and public.firebase_uid() is not null
      and public.firebase_uid() in (a.guardian_uid, a.therapist_uid)
  )
$$;

drop policy if exists "abber notes read" on storage.objects;
create policy "abber notes read" on storage.objects
  for select to anon, authenticated
  using (bucket_id = 'notes' and public.video_note_member((storage.foldername(name))[1]));

-- الرفع: طرف بالحجز، واسم الملف بيبلّش بـ uid تبعه (ما بيقدر ينتحل الطرف التاني)
drop policy if exists "abber notes insert" on storage.objects;
create policy "abber notes insert" on storage.objects
  for insert to anon, authenticated
  with check (bucket_id = 'notes'
              and public.video_note_member((storage.foldername(name))[1])
              and split_part(storage.filename(name), '-', 1) = public.firebase_uid());

-- الحذف: صاحب الفيديو، أو ولي الأمر (أي فيديو بحجزه)
drop policy if exists "abber notes delete" on storage.objects;
create policy "abber notes delete" on storage.objects
  for delete to anon, authenticated
  using (bucket_id = 'notes'
         and public.video_note_member((storage.foldername(name))[1])
         and (split_part(storage.filename(name), '-', 1) = public.firebase_uid()
              or split_part((storage.foldername(name))[1], '_', 1) = public.firebase_uid()));
