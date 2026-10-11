-- ============================================================
-- Baytna — Storage RLS Policies for bucket "receipts"
-- شغّلها مرة واحدة في Supabase → SQL Editor
-- ============================================================

-- 1) أي مستخدم مسجّل يقدر يرفع
CREATE POLICY "Authenticated users can upload receipts"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'receipts');

-- 2) أي مستخدم مسجّل يقدر يقرأ
CREATE POLICY "Authenticated users can read receipts"
ON storage.objects
FOR SELECT
TO authenticated
USING (bucket_id = 'receipts');

-- 3) أي مستخدم مسجّل يقدر يحدّث (upsert)
CREATE POLICY "Authenticated users can update receipts"
ON storage.objects
FOR UPDATE
TO authenticated
USING (bucket_id = 'receipts')
WITH CHECK (bucket_id = 'receipts');

-- 4) أي مستخدم مسجّل يقدر يحذف
CREATE POLICY "Authenticated users can delete receipts"
ON storage.objects
FOR DELETE
TO authenticated
USING (bucket_id = 'receipts');
