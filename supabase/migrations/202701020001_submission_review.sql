begin;

-- Reviewer decisions on contributions. Existing source, GTIN and publication
-- rules are left exactly as they are.
alter table public.navilo_submissions
 add column if not exists reviewed_at timestamptz,
 add column if not exists rejection_reason text
  check (rejection_reason is null or length(trim(rejection_reason)) between 1 and 500);

-- The one-argument version only raised an error since 202610130002.
drop function if exists public.navilo_approve_submission(uuid);

create or replace function public.navilo_approve_submission(
 p_submission_id uuid,
 p_source_type text,
 p_source_url text,
 p_verified_at timestamptz
)
returns void language plpgsql security definer set search_path = '' as $$
declare submission public.navilo_submissions;
begin
 if p_source_type is null or p_source_url is null or p_verified_at is null then
  raise exception 'source_type, source_url and verified_at are required';
 end if;
 if p_verified_at > now() then
  raise exception 'verified_at cannot be in the future';
 end if;

 select * into submission from public.navilo_submissions s
  where s.id = p_submission_id and s.status = 'pending' for update;
 if not found then raise exception 'Pending submission not found'; end if;

 -- Two statements on purpose: navilo_guard_source_review resets the
 -- verification whenever an existing row's content or source changes.
 insert into public.navilo_catalog as c
  (barcode, category, product_name, ingredients, language, source_note, source_type, source_url)
 values
  (submission.barcode, submission.category, submission.product_name, submission.ingredients,
   submission.language, submission.source_note, p_source_type, p_source_url)
 on conflict (barcode, category) do update set
  product_name = excluded.product_name,
  ingredients = excluded.ingredients,
  language = excluded.language,
  source_note = excluded.source_note,
  source_type = excluded.source_type,
  source_url = excluded.source_url,
  reviewed_at = now(),
  revision = c.revision + 1;

 -- navilo_provenance_state checks the source type, HTTPS address and GTIN here.
 update public.navilo_catalog c
  set status = 'verified', verified_at = p_verified_at
  where c.barcode = submission.barcode and c.category = submission.category;

 update public.navilo_submissions s
  set status = 'approved', reviewed_at = now()
  where s.id = p_submission_id;
end;
$$;

create or replace function public.navilo_reject_submission(
 p_submission_id uuid,
 p_reason text
)
returns void language plpgsql security definer set search_path = '' as $$
begin
 if p_reason is null or length(trim(p_reason)) = 0 then
  raise exception 'A rejection reason is required';
 end if;
 update public.navilo_submissions s
  set status = 'rejected', rejection_reason = trim(p_reason), reviewed_at = now()
  where s.id = p_submission_id and s.status = 'pending';
 if not found then raise exception 'Pending submission not found'; end if;
end;
$$;

revoke all on function public.navilo_approve_submission(uuid, text, text, timestamptz)
 from public, anon, authenticated;
grant execute on function public.navilo_approve_submission(uuid, text, text, timestamptz)
 to service_role;
revoke all on function public.navilo_reject_submission(uuid, text)
 from public, anon, authenticated;
grant execute on function public.navilo_reject_submission(uuid, text) to service_role;

notify pgrst, 'reload schema';
commit;
