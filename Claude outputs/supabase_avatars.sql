-- عَبِّر: مكان صور الحسابات (ولي الأمر، الطفل، الأخصائية) بـ Supabase Storage
-- الدخول من Firebase (abber-245dd). توكن Firebase ما فيه role، فالطلبات بتوصل كـ anon،
-- والقواعد بتتحقق من التوكن نفسه (المُصدر، المشروع، ومش حساب مجهول).

-- 1) معرّف مستخدم Firebase من التوكن، أو null إذا التوكن مش من مشروعنا أو حساب مجهول
create or replace function public.firebase_uid()
returns text
language sql
stable
as $$
  select case
    when auth.jwt() ->> 'iss' = 'https://securetoken.google.com/abber-245dd'
     and auth.jwt() ->> 'aud' = 'abber-245dd'
     and coalesce(auth.jwt() -> 'firebase' ->> 'sign_in_provider', '') <> 'anonymous'
    then auth.jwt() ->> 'sub'
    else null
  end
$$;

-- 2) الـ bucket: خاص (مش عام)، لحد 2 ميغا للصورة، صور بس
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', false, 2097152, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- 3) القواعد. المسار لازم يبلّش بمعرّف المستخدم: {uid}/profile.jpg أو {uid}/children/{childId}.jpg
drop policy if exists "avatars: signed-in users read" on storage.objects;
drop policy if exists "avatars: owner uploads" on storage.objects;
drop policy if exists "avatars: owner updates" on storage.objects;
drop policy if exists "avatars: owner deletes" on storage.objects;

-- أي مستخدم داخل (مش مجهول) بيشوف الصور، عشان ولي الأمر يشوف صورة الأخصائية وهي تشوف صورة الطفل
create policy "avatars: signed-in users read"
on storage.objects for select
to anon, authenticated
using (bucket_id = 'avatars' and public.firebase_uid() is not null);

-- كل مستخدم بيرفع ويعدّل ويحذف بمجلده هو بس
create policy "avatars: owner uploads"
on storage.objects for insert
to anon, authenticated
with check (bucket_id = 'avatars'
  and public.firebase_uid() is not null
  and (storage.foldername(name))[1] = public.firebase_uid());

create policy "avatars: owner updates"
on storage.objects for update
to anon, authenticated
using (bucket_id = 'avatars'
  and (storage.foldername(name))[1] = public.firebase_uid())
with check (bucket_id = 'avatars'
  and (storage.foldername(name))[1] = public.firebase_uid());

create policy "avatars: owner deletes"
on storage.objects for delete
to anon, authenticated
using (bucket_id = 'avatars'
  and (storage.foldername(name))[1] = public.firebase_uid());
