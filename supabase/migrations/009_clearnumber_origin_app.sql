-- ============================================================
-- Pul Planning — Migration 009
-- ClearNumber handoff origin allow-list
--
-- NOT applied by this commit. .github/workflows/deploy.yml only
-- publishes the repo to GitHub Pages and does not run SQL.
-- Apply this file to the Pul Supabase project (Ola Financial,
-- kwymfdbvfzexhckuaorh) by whoever has database access, and only
-- after reading the live function:
--
--   select pg_get_functiondef('private.clearnumber_origin_allowed()'::regprocedure);
--
-- Confirm that read shows no hosts besides the ones replaced
-- below. This file replaces only that function.
-- ============================================================

CREATE OR REPLACE FUNCTION private.clearnumber_origin_allowed()
RETURNS boolean
LANGUAGE plpgsql
STABLE
SET search_path = public
AS $$
DECLARE
  headers json;
  origin text;
  referer text;
BEGIN
  BEGIN
    headers := nullif(current_setting('request.headers', true), '')::json;
  EXCEPTION WHEN others THEN
    RETURN false;
  END;
  IF headers IS NULL THEN
    RETURN false;
  END IF;

  origin := lower(btrim(coalesce(headers->>'origin', '')));
  referer := lower(btrim(coalesce(headers->>'referer', '')));

  -- A non-empty Origin wins. Do not let a forged Referer override it.
  IF origin <> '' THEN
    RETURN origin = 'https://clearnumber.kaluaja.org'
      OR origin = 'https://app.clearnumber.ng'
      OR origin = 'https://app.clearnumber.app'
      OR origin ~ '^http://(localhost|127\.0\.0\.1)(:[0-9]{1,5})?$';
  END IF;

  RETURN referer ~ '^https://(clearnumber\.kaluaja\.org|app\.clearnumber\.ng|app\.clearnumber\.app)([:/]|$)'
    OR referer ~ '^http://(localhost|127\.0\.0\.1)(:[0-9]{1,5})?([:/]|$)';
END;
$$;

REVOKE ALL ON FUNCTION private.clearnumber_origin_allowed() FROM PUBLIC, anon, authenticated;
