-- staff-only functions: no access without login
revoke execute on function public.kitchen_start(bigint), public.kitchen_ready(bigint, text), public.serve_order(bigint),
  public.cancel_order(bigint), public.resolve_call(bigint), public.settle_table(text, text),
  public.claim_owner(text), public.add_staff(text, text, text), public.remove_staff(uuid),
  public.my_role(), public.is_staff() from public, anon;
grant execute on function public.kitchen_start(bigint), public.kitchen_ready(bigint, text), public.serve_order(bigint),
  public.cancel_order(bigint), public.resolve_call(bigint), public.settle_table(text, text),
  public.claim_owner(text), public.add_staff(text, text, text), public.remove_staff(uuid),
  public.my_role(), public.is_staff() to authenticated;
-- internal helper: only used inside other functions
revoke execute on function public.require_role(text[]) from public, anon, authenticated;
-- guest functions stay open on purpose (table QR ordering without login)
grant execute on function public.place_order(text, jsonb), public.guest_table_status(text), public.guest_call(text, text),
  public.request_payment(text, text, text), public.submit_feedback(text, text) to anon, authenticated;
