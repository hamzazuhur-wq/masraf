-- Migration: fix check_budget_and_notify (SECURITY DEFINER + correct NEW usage) + add report generators
-- Apply in Supabase SQL editor if schema.sql already deployed.

CREATE OR REPLACE FUNCTION public.check_budget_and_notify()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public AS $$
DECLARE
  cat_budget numeric;
  spent numeric;
  ws uuid;
  cat_name text;
  m record;
BEGIN
  IF NEW.category_id IS NULL THEN RETURN NEW; END IF;
  IF NEW.type <> 'expense' THEN RETURN NEW; END IF;
  ws := NEW.workspace_id;
  SELECT budget, name INTO cat_budget, cat_name FROM public.categories WHERE id = NEW.category_id;
  IF cat_budget IS NULL OR cat_budget <= 0 THEN RETURN NEW; END IF;
  SELECT COALESCE(SUM(amount),0) INTO spent FROM public.transactions
   WHERE workspace_id = ws AND category_id = NEW.category_id AND type='expense';
  IF spent > cat_budget THEN
    FOR m IN SELECT user_id FROM public.workspace_members WHERE workspace_id = ws LOOP
      INSERT INTO public.notifications(workspace_id, user_id, type, title, body)
      VALUES (ws, m.user_id, 'over_budget',
        'تجاوزت الميزانية',
        'تجاوزت ميزانية ' || COALESCE(cat_name, 'التصنيف') || ' بـ ' || (spent - cat_budget)::text || ' ₺');
    END LOOP;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_tx_notify ON public.transactions;
CREATE TRIGGER trg_tx_notify
  AFTER INSERT ON public.transactions
  FOR EACH ROW EXECUTE FUNCTION public.check_budget_and_notify();

CREATE OR REPLACE FUNCTION public.generate_weekly_report()
RETURNS void LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public AS $$
DECLARE ws record; exp_try numeric; inc_try numeric; exp_usd numeric; inc_usd numeric; m record;
BEGIN
  FOR ws IN SELECT id FROM public.workspaces LOOP
    SELECT COALESCE(SUM(CASE WHEN type='expense' AND currency='TRY' THEN amount ELSE 0 END),0),
           COALESCE(SUM(CASE WHEN type='income'  AND currency='TRY' THEN amount ELSE 0 END),0),
           COALESCE(SUM(CASE WHEN type='expense' AND currency='USD' THEN amount ELSE 0 END),0),
           COALESCE(SUM(CASE WHEN type='income'  AND currency='USD' THEN amount ELSE 0 END),0)
    INTO exp_try, inc_try, exp_usd, inc_usd
    FROM public.transactions
    WHERE workspace_id = ws.id AND created_at >= now() - interval '7 days';
    FOR m IN SELECT user_id FROM public.workspace_members WHERE workspace_id = ws.id LOOP
      INSERT INTO public.notifications(workspace_id, user_id, type, title, body)
      VALUES (ws.id, m.user_id, 'report_weekly', 'تقريرك الأسبوعي',
        'صرف ' || exp_try::text || ' ₺' || CASE WHEN exp_usd>0 THEN ' + ' || exp_usd::text || ' $' ELSE '' END
        || ' · دخل ' || inc_try::text || ' ₺' || CASE WHEN inc_usd>0 THEN ' + ' || inc_usd::text || ' $' ELSE '' END);
    END LOOP;
  END LOOP;
END;
$$;

CREATE OR REPLACE FUNCTION public.generate_monthly_report()
RETURNS void LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public AS $$
DECLARE ws record; exp_try numeric; inc_try numeric; exp_usd numeric; inc_usd numeric; m record;
BEGIN
  FOR ws IN SELECT id FROM public.workspaces LOOP
    SELECT COALESCE(SUM(CASE WHEN type='expense' AND currency='TRY' THEN amount ELSE 0 END),0),
           COALESCE(SUM(CASE WHEN type='income'  AND currency='TRY' THEN amount ELSE 0 END),0),
           COALESCE(SUM(CASE WHEN type='expense' AND currency='USD' THEN amount ELSE 0 END),0),
           COALESCE(SUM(CASE WHEN type='income'  AND currency='USD' THEN amount ELSE 0 END),0)
    INTO exp_try, inc_try, exp_usd, inc_usd
    FROM public.transactions
    WHERE workspace_id = ws.id AND created_at >= date_trunc('month', now());
    FOR m IN SELECT user_id FROM public.workspace_members WHERE workspace_id = ws.id LOOP
      INSERT INTO public.notifications(workspace_id, user_id, type, title, body)
      VALUES (ws.id, m.user_id, 'report_monthly', 'تقريرك الشهري',
        'صرف ' || exp_try::text || ' ₺' || CASE WHEN exp_usd>0 THEN ' + ' || exp_usd::text || ' $' ELSE '' END
        || ' · دخل ' || inc_try::text || ' ₺' || CASE WHEN inc_usd>0 THEN ' + ' || inc_usd::text || ' $' ELSE '' END);
    END LOOP;
  END LOOP;
END;
$$;
