-- ============================================================
-- MASRAF — Supabase fresh setup migration
-- Project: ufnquuuurwjyiacripoe
-- Run: Supabase → SQL Editor → New query → paste → Run
-- Safe to re-run (uses IF NOT EXISTS / DROP IF EXISTS).
-- ============================================================

-- 0) Extensions
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 1) Enum types
DO $$ BEGIN
  CREATE TYPE workspace_role AS ENUM ('owner','manager','member');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE currency_code AS ENUM ('TRY','USD');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE tx_type AS ENUM ('expense','income');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE notif_type AS ENUM ('invite','over_budget','report_weekly','report_monthly');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- 2) Tables
CREATE TABLE IF NOT EXISTS public.workspaces (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name          text NOT NULL,
  icon          text NOT NULL DEFAULT '🏠',
  owner_id      uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  invite_code   text NOT NULL UNIQUE DEFAULT encode(gen_random_bytes(4),'hex'),
  invite_link   text,
  exchange_rate numeric NOT NULL DEFAULT 40,
  created_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.workspace_members (
  workspace_id  uuid NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  user_id       uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role          workspace_role NOT NULL DEFAULT 'member',
  joined_at     timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (workspace_id, user_id)
);

CREATE TABLE IF NOT EXISTS public.categories (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  workspace_id  uuid NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  name          text NOT NULL,
  icon          text NOT NULL DEFAULT '📦',
  type          tx_type NOT NULL DEFAULT 'expense',
  parent_id     uuid REFERENCES public.categories(id) ON DELETE CASCADE,
  budget        numeric NOT NULL DEFAULT 0,
  created_by    uuid NOT NULL REFERENCES auth.users(id),
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.transactions (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  workspace_id  uuid NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  category_id   uuid REFERENCES public.categories(id) ON DELETE SET NULL,
  type          tx_type NOT NULL DEFAULT 'expense',
  amount        numeric NOT NULL CHECK (amount > 0),
  currency      currency_code NOT NULL DEFAULT 'TRY',
  spent_by      uuid NOT NULL REFERENCES auth.users(id),
  note          text,
  attachment    text,
  created_by    uuid NOT NULL REFERENCES auth.users(id),
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.notifications (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  workspace_id  uuid NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  user_id       uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  type          notif_type NOT NULL,
  title         text NOT NULL,
  body          text,
  related_id    uuid,
  is_read       boolean NOT NULL DEFAULT false,
  created_at    timestamptz NOT NULL DEFAULT now()
);

-- 3) Indexes
CREATE INDEX IF NOT EXISTS idx_ws_members_user ON public.workspace_members(user_id);
CREATE INDEX IF NOT EXISTS idx_cat_ws ON public.categories(workspace_id);
CREATE INDEX IF NOT EXISTS idx_cat_parent ON public.categories(parent_id);
CREATE INDEX IF NOT EXISTS idx_tx_ws ON public.transactions(workspace_id);
CREATE INDEX IF NOT EXISTS idx_tx_created ON public.transactions(workspace_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_notif_user ON public.notifications(user_id, created_at DESC);

-- 4) Helper
CREATE OR REPLACE FUNCTION public.is_member(ws uuid)
RETURNS boolean LANGUAGE sql STABLE AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.workspace_members m
    WHERE m.workspace_id = ws AND m.user_id = auth.uid()
  );
$$;

-- 5) RLS enable
ALTER TABLE public.workspaces        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workspace_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions      ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications     ENABLE ROW LEVEL SECURITY;

-- 6) RLS policies (workspaces)
DROP POLICY IF EXISTS ws_member_select ON public.workspaces;
DROP POLICY IF EXISTS ws_owner_insert  ON public.workspaces;
DROP POLICY IF EXISTS ws_owner_update  ON public.workspaces;
DROP POLICY IF EXISTS ws_owner_delete  ON public.workspaces;
CREATE POLICY ws_member_select ON public.workspaces
  FOR SELECT USING (public.is_member(id));
CREATE POLICY ws_owner_insert ON public.workspaces
  FOR INSERT WITH CHECK (owner_id = auth.uid());
CREATE POLICY ws_owner_update ON public.workspaces
  FOR UPDATE USING (public.is_member(id)) WITH CHECK (public.is_member(id));
CREATE POLICY ws_owner_delete ON public.workspaces
  FOR DELETE USING (owner_id = auth.uid());

-- 7) RLS policies (workspace_members)
DROP POLICY IF EXISTS mem_select       ON public.workspace_members;
DROP POLICY IF EXISTS mem_insert_owner ON public.workspace_members;
DROP POLICY IF EXISTS mem_delete_owner ON public.workspace_members;
CREATE POLICY mem_select ON public.workspace_members
  FOR SELECT USING (public.is_member(workspace_id));
CREATE POLICY mem_insert_owner ON public.workspace_members
  FOR INSERT WITH CHECK (
    (SELECT owner_id FROM public.workspaces w WHERE w.id = workspace_id) = auth.uid()
    OR auth.uid() = user_id
  );
CREATE POLICY mem_delete_owner ON public.workspace_members
  FOR DELETE USING (
    (SELECT owner_id FROM public.workspaces w WHERE w.id = workspace_id) = auth.uid()
  );

-- 8) RLS policies (categories)
DROP POLICY IF EXISTS cat_select ON public.categories;
DROP POLICY IF EXISTS cat_insert ON public.categories;
DROP POLICY IF EXISTS cat_update ON public.categories;
DROP POLICY IF EXISTS cat_delete ON public.categories;
CREATE POLICY cat_select ON public.categories
  FOR SELECT USING (public.is_member(workspace_id));
CREATE POLICY cat_insert ON public.categories
  FOR INSERT WITH CHECK (public.is_member(workspace_id));
CREATE POLICY cat_update ON public.categories
  FOR UPDATE USING (
    public.is_member(workspace_id) AND (
      created_by = auth.uid()
      OR (SELECT role FROM public.workspace_members m
          WHERE m.workspace_id = workspace_id AND m.user_id = auth.uid())
         IN ('owner','manager')
    )
  );
CREATE POLICY cat_delete ON public.categories
  FOR DELETE USING (
    (SELECT role FROM public.workspace_members m
     WHERE m.workspace_id = workspace_id AND m.user_id = auth.uid())
    IN ('owner','manager')
  );

-- 9) RLS policies (transactions)
DROP POLICY IF EXISTS tx_select ON public.transactions;
DROP POLICY IF EXISTS tx_insert ON public.transactions;
DROP POLICY IF EXISTS tx_update ON public.transactions;
DROP POLICY IF EXISTS tx_delete ON public.transactions;
CREATE POLICY tx_select ON public.transactions
  FOR SELECT USING (public.is_member(workspace_id));
CREATE POLICY tx_insert ON public.transactions
  FOR INSERT WITH CHECK (public.is_member(workspace_id));
CREATE POLICY tx_update ON public.transactions
  FOR UPDATE USING (
    public.is_member(workspace_id) AND (
      created_by = auth.uid()
      OR (SELECT role FROM public.workspace_members m
          WHERE m.workspace_id = workspace_id AND m.user_id = auth.uid())
         IN ('owner','manager')
    )
  );
CREATE POLICY tx_delete ON public.transactions
  FOR DELETE USING (
    created_by = auth.uid()
    OR (SELECT role FROM public.workspace_members m
        WHERE m.workspace_id = workspace_id AND m.user_id = auth.uid())
       IN ('owner','manager')
  );

-- 10) RLS policies (notifications)
DROP POLICY IF EXISTS notif_select ON public.notifications;
DROP POLICY IF EXISTS notif_insert ON public.notifications;
DROP POLICY IF EXISTS notif_update ON public.notifications;
DROP POLICY IF EXISTS notif_delete ON public.notifications;
CREATE POLICY notif_select ON public.notifications
  FOR SELECT USING (user_id = auth.uid());
CREATE POLICY notif_insert ON public.notifications
  FOR INSERT WITH CHECK (
    public.is_member(workspace_id) AND user_id = auth.uid()
  );
CREATE POLICY notif_update ON public.notifications
  FOR UPDATE USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
CREATE POLICY notif_delete ON public.notifications
  FOR DELETE USING (user_id = auth.uid());

-- 11) RPC: create_workspace
CREATE OR REPLACE FUNCTION public.create_workspace(p_name text)
RETURNS SETOF public.workspaces
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_id  uuid;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'not_authenticated' USING ERRCODE = '28000';
  END IF;
  INSERT INTO public.workspaces(name, owner_id)
    VALUES (p_name, v_uid)
    RETURNING id INTO v_id;
  RETURN QUERY SELECT * FROM public.workspaces WHERE id = v_id;
END;
$$;

-- 12) RPC: list_my_workspaces
CREATE OR REPLACE FUNCTION public.list_my_workspaces()
RETURNS SETOF public.workspaces
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT w.* FROM public.workspaces w
  JOIN public.workspace_members m ON m.workspace_id = w.id
  WHERE m.user_id = auth.uid()
  ORDER BY w.created_at;
$$;

-- 13) RPC: join_via_invite
CREATE OR REPLACE FUNCTION public.join_via_invite(p_code text)
RETURNS TABLE(workspace_id uuid, name text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  ws_id   uuid;
  ws_name text;
BEGIN
  SELECT id, name INTO ws_id, ws_name
    FROM public.workspaces WHERE invite_code = p_code;
  IF ws_id IS NULL THEN
    RETURN;
  END IF;
  INSERT INTO public.workspace_members(workspace_id, user_id, role)
    VALUES (ws_id, auth.uid(), 'member')
    ON CONFLICT DO NOTHING;
  RETURN QUERY SELECT ws_id, ws_name;
END;
$$;

-- 14) Trigger: on_workspace_created (add owner as member + seed default categories)
CREATE OR REPLACE FUNCTION public.on_workspace_created()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  INSERT INTO public.workspace_members(workspace_id, user_id, role)
  VALUES (NEW.id, NEW.owner_id, 'owner');

  INSERT INTO public.categories(workspace_id, name, icon, type, budget, created_by) VALUES
    (NEW.id, 'إيجار',   '🏠', 'expense', 15000, NEW.owner_id),
    (NEW.id, 'فواتير',  '💡', 'expense',  4000, NEW.owner_id),
    (NEW.id, 'بقالة',   '🛒', 'expense',  7000, NEW.owner_id),
    (NEW.id, 'مأكولات', '🍔', 'expense',  5000, NEW.owner_id),
    (NEW.id, 'مواصلات', '🚌', 'expense',  3000, NEW.owner_id),
    (NEW.id, 'صحة',     '💊', 'expense',  2000, NEW.owner_id),
    (NEW.id, 'متفرقات', '📦', 'expense',  1500, NEW.owner_id),
    (NEW.id, 'راتب',    '💰', 'income',      0, NEW.owner_id),
    (NEW.id, 'هدايا',   '🎁', 'income',      0, NEW.owner_id),
    (NEW.id, 'أخرى',    '➕', 'income',      0, NEW.owner_id);

  INSERT INTO public.categories(workspace_id, name, icon, type, parent_id, budget, created_by)
  SELECT NEW.id, s.name, s.icon, 'expense', c.id, 0, NEW.owner_id
  FROM (VALUES
        ('كهرباء', '⚡'),
        ('ماء',    '💧'),
        ('غاز',    '🔥'),
        ('إنترنت', '📶'),
        ('هاتف',   '📱')
  ) AS s(name, icon)
  JOIN public.categories c
    ON c.workspace_id = NEW.id AND c.name = 'فواتير';

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_workspace_created ON public.workspaces;
CREATE TRIGGER trg_workspace_created
  AFTER INSERT ON public.workspaces
  FOR EACH ROW EXECUTE FUNCTION public.on_workspace_created();

-- 15) Trigger: check_budget_and_notify
CREATE OR REPLACE FUNCTION public.check_budget_and_notify()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  cat_budget numeric;
  spent      numeric;
  cat_name   text;
  m          record;
BEGIN
  IF NEW.category_id IS NULL THEN
    RETURN NEW;
  END IF;
  IF NEW.type <> 'expense' THEN
    RETURN NEW;
  END IF;
  SELECT budget, name INTO cat_budget, cat_name
    FROM public.categories WHERE id = NEW.category_id;
  IF cat_budget IS NULL OR cat_budget <= 0 THEN
    RETURN NEW;
  END IF;
  SELECT COALESCE(SUM(amount), 0) INTO spent
    FROM public.transactions
   WHERE workspace_id = NEW.workspace_id
     AND category_id  = NEW.category_id
     AND type         = 'expense';
  IF spent > cat_budget THEN
    FOR m IN
      SELECT user_id FROM public.workspace_members
       WHERE workspace_id = NEW.workspace_id
    LOOP
      INSERT INTO public.notifications(workspace_id, user_id, type, title, body)
      VALUES (
        NEW.workspace_id,
        m.user_id,
        'over_budget',
        'تجاوزت الميزانية',
        'تجاوزت ميزانية ' || COALESCE(cat_name, 'التصنيف')
        || ' بـ ' || (spent - cat_budget)::text || ' ₺'
      );
    END LOOP;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_tx_notify ON public.transactions;
CREATE TRIGGER trg_tx_notify
  AFTER INSERT ON public.transactions
  FOR EACH ROW EXECUTE FUNCTION public.check_budget_and_notify();

-- 16) Storage: bucket 'receipts' + policies
INSERT INTO storage.buckets (id, name, public)
  VALUES ('receipts', 'receipts', true)
  ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "receipts_select" ON storage.objects;
DROP POLICY IF EXISTS "receipts_insert" ON storage.objects;
DROP POLICY IF EXISTS "receipts_update" ON storage.objects;
DROP POLICY IF EXISTS "receipts_delete" ON storage.objects;

CREATE POLICY "receipts_select" ON storage.objects
  FOR SELECT TO authenticated, anon
  USING (bucket_id = 'receipts');

CREATE POLICY "receipts_insert" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'receipts');

CREATE POLICY "receipts_update" ON storage.objects
  FOR UPDATE TO authenticated
  USING (bucket_id = 'receipts')
  WITH CHECK (bucket_id = 'receipts');

CREATE POLICY "receipts_delete" ON storage.objects
  FOR DELETE TO authenticated
  USING (bucket_id = 'receipts');

-- 17) Reload PostgREST schema cache
NOTIFY pgrst, 'reload schema';
