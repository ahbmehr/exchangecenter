-- ═══ J-5 مرحلهٔ جلو — نسخهٔ عملیاتی (Phase 4 Stage 1 — 2026-12-22) ═══
-- ورودی‌های عملیاتی این نسخه عمداً NULL هستند؛ بدون تعیین صریح، اجرا متوقف می‌شود:
--   (الف) v_pin  — فقط توسط مالک تعیین/تأیید می‌شود؛ پیش‌فرض NULL → STOP-PIN (هیچ پین پیش‌فرضی نیست)
--   (ب) v_ts    — OPERATION_TS واحد بر مبنای UTC با دقت میلی‌ثانیه؛ پیش‌فرض NULL → STOP-TS
--       تولید: SELECT date_trunc('millisecond', now() AT TIME ZONE 'UTC');  → timestamp(3) بدون منطقهٔ زمانی
--       همان مقدار واحد در Forward و Rollback و رکورد مستندات عملیات استفاده می‌شود.
--   (ج) v_snap_* — بازتولید کامل از تولیدکنندهٔ S1 (پایین)؛ هر سه آرایه + md5 با هم
-- گاردهای STOP-PIN/STOP-TS پیش از هر عملیات تغییردهنده داده‌اند؛ هیچ مسیر پیش‌فرض خودکاری وجود ندارد.
-- ترتیب ثابت قفل‌ها: (۰) جدول PlatformAdmin ← (۱) ردیف‌های ۸۵ PlatformAdmin ←
--   (۲) ردیف User پین ← (۳) ردیف‌های AdminRoleAssignment پین ← (۴) ردیف super_admin در AdminRole
BEGIN;
SET LOCAL TimeZone = 'UTC';
-- (۰) قفل سطح جدول، پیش از هر قفل ردیفی: نوشتن‌های هم‌زمان PlatformAdmin
--     (شامل INSERT خارج از فهرست — سناریوی درج هم‌زمان) را می‌ایستاند؛
--     خوانندگان (ACCESS SHARE) آزادند؛ SHARE ROW EXCLUSIVE با خودش هم انحصاری است (ترتیب‌دهی هم‌زمانی دو J-5).
LOCK TABLE "PlatformAdmin" IN SHARE ROW EXCLUSIVE MODE;
DO $$
DECLARE
  -- ── ورودی‌های عملیات ──
  v_pin text := NULL;   -- ← فقط تعیین/تأیید مالک؛ NULL/خالی/نامعتبر → STOP-PIN (بدون پین پیش‌فرض)
  v_ts  text := NULL;   -- ← فقط تعیین مالک/اپراتور مجاز؛ NULL/خالی/نامعتبر → STOP-TS (بدون مقدار ثابت)
  v_snap_ids text[] := ARRAY['cmxxdmvk7000enzf1y0rbe161', 'cmxxdnz66000enzjy4j4uaxvn', 'cmxxdo86c0003nzll4no0z9en', 'cmxxdofvb0003nznb8n7spi9z', 'cmxxdomav000enzosm3rq4e73', 'cmxxdoo0n0007nzpgetpd86em', 'cmxxdoq2p0007nzpyllf957cg', 'cmxxdorx70007nzqgsp4ox1qo', 'cmxxdotjj0007nzqy4aatqs9r', 'cmxxdowv40007nzry1efju0x4', 'cmxxds2fe0007nzz331c9gdz0', 'cmxxds3ts0007nzzl1p832j1z', 'cmxxds6240007nz03ces4jb6c', 'cmxxds8890007nz0mfdwbmu3b', 'cmxxds9y40007nz145zy0c0w7', 'cmxxdsbkg0007nz1m2i9i7v4e', 'cmxxdsjug0003nz3o9jq2dz21', 'cmxxdsrv00003nz5dc7o9hnhq', 'cmxxdsy81000enz6v0rp6gqik', 'cmxxdt0340007nz7jzxkjartq', 'cmxxdt2630007nz8133vgxxv1', 'cmxxdt3y00007nz8jbe7m4lv8', 'cmxxdt5iz0007nz91svmlmc7u', 'cmxxdt74t0007nz9jnawpy11m', 'cmxxdt8m10007nza1aivkybr4', 'cmxxfh9xk000enzabsi563i4r', 'cmxxfsoo5000enzmvkrd8e4ti', 'cmxxft2240003nzoii5c861nl', 'cmxxftdv90003nzq8ao7ll4q0', 'cmxxftlex000enzrr3zmny57h', 'cmxxftoa70007nzsdl1shn00l', 'cmxxftrq00007nzsvz84oceuq', 'cmxxfttfo0007nztdoofnoijw', 'cmxxftv4l0007nztv9bpoc1ij', 'cmxxftwum0007nzudfyefrqwr', 'cmxxftyuz0007nzuvqcm47oqd', 'cmxxfwp34000enz27f4cuc9ec', 'cmxxfytdh0003nz6f58kvqe2b', 'cmxxfz2570003nz84w6bburmz', 'cmxxfz962000enz9nqps5re3o', 'cmxxfzc2b0007nza92g0hzm90', 'cmxxfze800007nzar2duojts3', 'cmxxfzfom0007nzb9lh0ubb7k', 'cmxxfzhlv0007nzbr962slbj0', 'cmxxfzj640007nzcazlfarkzw', 'cmxxfzksf0007nzcs4vua0019', 'cmxxg1rlr000enzgncqykvbg4', 'cmxxg6ky90003nzk4snh5q8dk', 'cmxxg6tqh0003nzluvt0r87jw', 'cmxxg70sq000enznd620bwl5n', 'cmxxg73gn0007nznzltw1mjc5', 'cmxxg75vh0007nzohc3foeamv', 'cmxxg77qh0007nzoz36giuar8', 'cmxxg79iz0007nzpioxdl43iy', 'cmxxg7bd40007nzq0zqpa0n1a', 'cmxxg7crx0007nzqi4ajjj1pt', 'cmxxhe7a4000enziqdvh3gzwq', 'cmxxhen350003nzkecvywrcg1', 'cmxxheyki0003nzm3qz1089tq', 'cmxxhf5xw000enznnk0hhwcyw', 'cmxxhf9cq0007nzo932n2ra5u', 'cmxxhfbkz0007nzorq6j6ygun', 'cmxxhfduy0007nzp9taamqvpj', 'cmxxhffj20007nzpr163a0h9q', 'cmxxhfhds0007nzq975zs4dv0', 'cmxxhfj0k0007nzqrm3pqnjcq', 'cmxxj0kw2000enzyxdkqvf845', 'cmxxj0vli0003nz0kx16txbx7', 'cmxxj14450003nz2ajzzrn6c5', 'cmxxj1b25000enz3t4n8o4o8f', 'cmxxj1e680007nz4ghh1dzzmm', 'cmxxj1g9k0007nz4ybma45tx1', 'cmxxj1i330007nz5g6zy4u6d1', 'cmxxj1jq70007nz5yvx6v37rl', 'cmxxj1ldt0007nz6gfnz5l8jq', 'cmxxj1msm0007nz6yepiela7r', 'cmxxkk66t0003nzrjagrfqinu', 'cmxxkkepf0003nzt8m2q7g895', 'cmxxkklzx000enzusknewfim6', 'cmxxkkp890007nzvef3a44pyk', 'cmxxkkrm90007nzvw0cf4zc2z', 'cmxxkktg50007nzwe7d9pv1u8', 'cmxxkkvtg0007nzwwjlavl76g', 'cmxxkky2b0007nzxe1ezomxbf', 'cmxxkl00i0007nzxwhvutt3p5'];
  v_snap_sts text[] := ARRAY['ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE', 'ACTIVE'];
  v_snap_ups timestamp[] := ARRAY[TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211', TIMESTAMP '2026-12-21 22:25:02.211'];
  v_snap_md5 text := 'b6a1e0683f12db4fb66ff95e09954127';
  -- ── فهرست مصوب §۱۲.۳.۲ (مرجع انسانی؛ فقط‌خواندنی) ──
  v_ids text[] := ARRAY['cmxxdmvk7000enzf1y0rbe161', 'cmxxdnz66000enzjy4j4uaxvn', 'cmxxdo86c0003nzll4no0z9en', 'cmxxdofvb0003nznb8n7spi9z', 'cmxxdomav000enzosm3rq4e73', 'cmxxdoo0n0007nzpgetpd86em', 'cmxxdoq2p0007nzpyllf957cg', 'cmxxdorx70007nzqgsp4ox1qo', 'cmxxdotjj0007nzqy4aatqs9r', 'cmxxdowv40007nzry1efju0x4', 'cmxxds2fe0007nzz331c9gdz0', 'cmxxds3ts0007nzzl1p832j1z', 'cmxxds6240007nz03ces4jb6c', 'cmxxds8890007nz0mfdwbmu3b', 'cmxxds9y40007nz145zy0c0w7', 'cmxxdsbkg0007nz1m2i9i7v4e', 'cmxxdsjug0003nz3o9jq2dz21', 'cmxxdsrv00003nz5dc7o9hnhq', 'cmxxdsy81000enz6v0rp6gqik', 'cmxxdt0340007nz7jzxkjartq', 'cmxxdt2630007nz8133vgxxv1', 'cmxxdt3y00007nz8jbe7m4lv8', 'cmxxdt5iz0007nz91svmlmc7u', 'cmxxdt74t0007nz9jnawpy11m', 'cmxxdt8m10007nza1aivkybr4', 'cmxxfh9xk000enzabsi563i4r', 'cmxxfsoo5000enzmvkrd8e4ti', 'cmxxft2240003nzoii5c861nl', 'cmxxftdv90003nzq8ao7ll4q0', 'cmxxftlex000enzrr3zmny57h', 'cmxxftoa70007nzsdl1shn00l', 'cmxxftrq00007nzsvz84oceuq', 'cmxxfttfo0007nztdoofnoijw', 'cmxxftv4l0007nztv9bpoc1ij', 'cmxxftwum0007nzudfyefrqwr', 'cmxxftyuz0007nzuvqcm47oqd', 'cmxxfwp34000enz27f4cuc9ec', 'cmxxfytdh0003nz6f58kvqe2b', 'cmxxfz2570003nz84w6bburmz', 'cmxxfz962000enz9nqps5re3o', 'cmxxfzc2b0007nza92g0hzm90', 'cmxxfze800007nzar2duojts3', 'cmxxfzfom0007nzb9lh0ubb7k', 'cmxxfzhlv0007nzbr962slbj0', 'cmxxfzj640007nzcazlfarkzw', 'cmxxfzksf0007nzcs4vua0019', 'cmxxg1rlr000enzgncqykvbg4', 'cmxxg6ky90003nzk4snh5q8dk', 'cmxxg6tqh0003nzluvt0r87jw', 'cmxxg70sq000enznd620bwl5n', 'cmxxg73gn0007nznzltw1mjc5', 'cmxxg75vh0007nzohc3foeamv', 'cmxxg77qh0007nzoz36giuar8', 'cmxxg79iz0007nzpioxdl43iy', 'cmxxg7bd40007nzq0zqpa0n1a', 'cmxxg7crx0007nzqi4ajjj1pt', 'cmxxhe7a4000enziqdvh3gzwq', 'cmxxhen350003nzkecvywrcg1', 'cmxxheyki0003nzm3qz1089tq', 'cmxxhf5xw000enznnk0hhwcyw', 'cmxxhf9cq0007nzo932n2ra5u', 'cmxxhfbkz0007nzorq6j6ygun', 'cmxxhfduy0007nzp9taamqvpj', 'cmxxhffj20007nzpr163a0h9q', 'cmxxhfhds0007nzq975zs4dv0', 'cmxxhfj0k0007nzqrm3pqnjcq', 'cmxxj0kw2000enzyxdkqvf845', 'cmxxj0vli0003nz0kx16txbx7', 'cmxxj14450003nz2ajzzrn6c5', 'cmxxj1b25000enz3t4n8o4o8f', 'cmxxj1e680007nz4ghh1dzzmm', 'cmxxj1g9k0007nz4ybma45tx1', 'cmxxj1i330007nz5g6zy4u6d1', 'cmxxj1jq70007nz5yvx6v37rl', 'cmxxj1ldt0007nz6gfnz5l8jq', 'cmxxj1msm0007nz6yepiela7r', 'cmxxkk66t0003nzrjagrfqinu', 'cmxxkkepf0003nzt8m2q7g895', 'cmxxkklzx000enzusknewfim6', 'cmxxkkp890007nzvef3a44pyk', 'cmxxkkrm90007nzvw0cf4zc2z', 'cmxxkktg50007nzwe7d9pv1u8', 'cmxxkkvtg0007nzwwjlavl76g', 'cmxxkky2b0007nzxe1ezomxbf', 'cmxxkl00i0007nzxwhvutt3p5'];
  v_op_ts timestamp;
  v_n int;
  v_legacy_ts constant timestamp := TIMESTAMP '2026-12-21 16:58:31.989';
  -- ── گارد یکتایی انتساب پین (Engineering Remediation 02 — کلید کامل JSONB) ──
  --  snapshot پیش از قفل ردیفی؛ بازبینی برابری دقیقِ id+roleId+assignedBy+createdAt (Fail-Closed, NULL-safe)
  v_asg_snap_pre   jsonb;
  v_asg_snap_post  jsonb;
BEGIN
  -- ── ۰. صحت ورودی‌ها (ورودی خالی/نامعتبر = توقف) ──
  -- (الف) پین: NULL/خالی/فاصله/placeholder → STOP-PIN؛ پیش از هر عضویت‌سنجی (بدون نتیجهٔ مبهم)
  IF v_pin IS NULL OR btrim(v_pin) = '' THEN
    RAISE 'STOP-PIN: هویت پین توسط مالک تعیین/تأیید نشده است.';
  END IF;
  IF v_pin <> btrim(v_pin) THEN
    RAISE 'STOP-PIN: شناسهٔ پین دارای فاصلهٔ اضافی است.';
  END IF;
  IF v_pin LIKE '<%' OR v_pin LIKE '%>' THEN
    RAISE 'STOP-PIN: مقدار پین placeholder است، نه شناسهٔ واقعی.';
  END IF;
  -- (ب) OPERATION_TS: قالب مصوب = به وقت UTC با دقیقاً ۳ رقم میلی‌ثانیه؛ بدون Offset/منطقهٔ زمانی/فاصلهٔ اضافی
  IF v_ts IS NULL OR btrim(v_ts) = '' THEN
    RAISE 'STOP-TS: OPERATION_TS تعیین/تأیید نشده است.';
  END IF;
  IF v_ts <> btrim(v_ts) THEN
    RAISE 'STOP-TS: OPERATION_TS دارای فاصلهٔ اضافی است.';
  END IF;
  IF v_ts !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}\.[0-9]{3}$' THEN
    RAISE 'STOP-TS: قالب OPERATION_TS مصوب نیست (انتظار: YYYY-MM-DD HH24:MI:SS.MS به وقت UTC؛ بدون Offset/منطقهٔ زمانی).';
  END IF;
  BEGIN
    v_op_ts := v_ts::timestamp;
  EXCEPTION WHEN others THEN
    RAISE 'STOP-TS: OPERATION_TS نامعتبر است.';
  END;
  -- (ج) آرایه‌های ورودی: حضور + طول دقیقاً ۸۵ (موازی) + نبود NULL در اعضا
  IF v_ids IS NULL OR v_snap_ids IS NULL OR v_snap_sts IS NULL OR v_snap_ups IS NULL
     OR coalesce(array_length(v_ids,1),0) <> 85
     OR coalesce(array_length(v_snap_ids,1),0) <> 85
     OR coalesce(array_length(v_snap_sts,1),0) <> 85
     OR coalesce(array_length(v_snap_ups,1),0) <> 85 THEN
    RAISE 'STOP-SNAP: کارت‌های Snapshot/فهرست ناقص است (انتظار ۸۵).';
  END IF;
  IF EXISTS (SELECT 1 FROM unnest(v_ids) x WHERE x IS NULL)
     OR EXISTS (SELECT 1 FROM unnest(v_snap_ids) x WHERE x IS NULL)
     OR EXISTS (SELECT 1 FROM unnest(v_snap_sts) x WHERE x IS NULL)
     OR EXISTS (SELECT 1 FROM unnest(v_snap_ups) x WHERE x IS NULL) THEN
    RAISE 'STOP-SNAP-NULL: عضو NULL در آرایه‌های ورودی مجاز نیست.';
  END IF;
  -- (د) یکتایی شناسه‌ها + دامنهٔ وضعیت‌ها + صحت فهرست §۱۲.۳.۲
  IF (SELECT COUNT(DISTINCT x) FROM unnest(v_ids) x) <> 85 THEN
    RAISE 'STOP-LIST-DUP: شناسه‌های فهرست §۱۲.۳.۲ تکراری است.';
  END IF;
  IF (SELECT COUNT(DISTINCT x) FROM unnest(v_snap_ids) x) <> 85 THEN
    RAISE 'STOP-SNAP: شناسه‌های Snapshot تکراری است.';
  END IF;
  IF EXISTS (SELECT 1 FROM unnest(v_snap_sts) x WHERE x IS NULL OR x <> 'ACTIVE') THEN
    RAISE 'STOP-SNAP-NOT-ACTIVE: وضعیت Snapshot باید فقط ACTIVE باشد.';
  END IF;
  IF EXISTS (SELECT 1 FROM unnest(v_ids) x(id) WHERE x.id LIKE 'pa\_%' ESCAPE '\') THEN
    RAISE 'STOP-LIST: فهرست §۱۲.۳.۲ نامعتبر است.';
  END IF;

  -- ── ۱. سازگاری درونی Snapshot: md5 + برابری مجموعه‌ها ──
  -- (محاسبهٔ md5 از خود آرایه‌ها؛ باید با md5 مصوب برابر باشد)
  IF (SELECT md5(string_agg(x.id || '|' || x.st || '|' || to_char(x.up,'YYYY-MM-DD HH24:MI:SS.MS'), E'\n' ORDER BY x.id))
      FROM unnest(v_snap_ids, v_snap_sts, v_snap_ups) AS x(id, st, up)) <> v_snap_md5 THEN
    RAISE 'STOP-SNAP-MD5: md5 محاسبه‌شده با md5 مصوب یکسان نیست.';
  END IF;
  -- برابری مجموعه‌ای Snapshot با فهرست §۱۲.۳.۲ (هر دو جهت)
  IF (SELECT COUNT(*) FROM unnest(v_snap_ids) a(id) WHERE a.id = ANY(v_ids)) <> 85
     OR (SELECT COUNT(*) FROM unnest(v_ids) b(id) WHERE b.id = ANY(v_snap_ids)) <> 85 THEN
    RAISE 'STOP-SNAP-SET: مجموعهٔ Snapshot با فهرست §۱۲.۳.۲ یکسان نیست.';
  END IF;

  -- ── ۲. تطبیق DB با Snapshot (پیش از قفل ردیفی) ──
  SELECT COUNT(*) INTO v_n
    FROM "PlatformAdmin" p
    JOIN unnest(v_snap_ids, v_snap_sts, v_snap_ups) WITH ORDINALITY s(id, st, up, ord)
      ON s.id = p.id
   WHERE p.status::text = s.st AND p."updatedAt" = s.up;
  IF v_n <> 85 THEN
    RAISE 'STOP-SNAP-DB: تطبیق DB با Snapshot = % (انتظار ۸۵)؛ حتی یک اختلاف = توقف کامل.', v_n;
  END IF;

  -- ── ۳. شرایط پین (عضویت در فهرست + بررسی‌های تک‌ردیفی و صریح) ──
  IF v_pin <> ALL(v_ids) THEN
    RAISE 'STOP-PIN-LIST: پین باید یکی از ۸۵ شناسهٔ فهرست باشد.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM "PlatformAdmin" WHERE id = v_pin AND status = 'ACTIVE') THEN
    RAISE 'STOP-PIN-PA: ردیف PlatformAdmin پین یافت نشد یا غیرفعال است.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM "PlatformAdmin" pa JOIN "User" u ON u.id = pa."userId"
                  WHERE pa.id = v_pin AND u.status = 'ACTIVE') THEN
    RAISE 'STOP-PIN-USER: ردیف User پین یافت نشد یا غیرفعال است.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM "PlatformAdmin" pa
                  JOIN "AdminRoleAssignment" a ON a."adminId" = pa.id
                  JOIN "AdminRole" r ON r.id = a."roleId"
                 WHERE pa.id = v_pin AND r.key = 'super_admin') THEN
    RAISE 'STOP-PIN-ROLE: انتساب نقش super_admin برای پین یافت نشد.';
  END IF;

  -- ── ۴. پیش‌شرط‌های کلان (پیش از قفل ردیفی) ──
  IF (SELECT COUNT(*) FROM "PlatformAdmin" WHERE id LIKE 'pa\_%' ESCAPE '\' AND status = 'DISABLED') <> 195
  OR (SELECT COUNT(*) FROM "PlatformAdmin" WHERE id LIKE 'pa\_%' ESCAPE '\' AND status = 'ACTIVE') <> 0 THEN
    RAISE 'STOP-LEGACY: وضعیت اولیهٔ ۱۹۵ ردیف Legacy نادرست است.';
  END IF;
  IF (SELECT COUNT(*) FROM "PlatformAdmin") <> 280 THEN
    RAISE 'STOP-TOTAL: تعداد کل ردیف‌های PlatformAdmin باید ۲۸۰ باشد.';
  END IF;

  -- ── ۴ب. Snapshot کامل (JSONB) مجموعهٔ انتساب‌های پین — پیش از قفل ردیفی؛ مرجعِ گارد برابری ──
  --  کلید: id + roleId + assignedBy + createdAt · مرتب‌سازی قطعی بر اساس id · NULL-safe (jsonb null)
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
           'id', a.id,
           'roleId', a."roleId",
           'assignedBy', a."assignedBy",
           'createdAt', to_char(a."createdAt", 'YYYY-MM-DD HH24:MI:SS.US')
         ) ORDER BY a.id), '[]'::jsonb)
    INTO v_asg_snap_pre
    FROM "AdminRoleAssignment" a
   WHERE a."adminId" = v_pin;
  IF jsonb_array_length(v_asg_snap_pre) < 1 THEN
    RAISE 'STOP-PIN-ASSIGN-SNAP: مجموعهٔ انتساب‌های پین در مرحلهٔ snapshot خالی است.';
  END IF;

  -- ── ۵. اخذ قفل ردیفی (ترتیب ثابت) ──
  -- (۱) ردیف‌های ۸۵ هدف
  SELECT COUNT(*) INTO v_n FROM (SELECT p2.id FROM "PlatformAdmin" p2 WHERE p2.id = ANY(v_ids) ORDER BY p2.id FOR UPDATE) q;
  IF v_n <> 85 THEN
    RAISE 'STOP-LOCK-PA: قفل ردیفی PlatformAdmin = % (انتظار ۸۵).', v_n;
  END IF;
  -- (۲) ردیف User پین
  SELECT COUNT(*) INTO v_n FROM (SELECT u2.id FROM "User" u2
   WHERE u2.id = (SELECT "userId" FROM "PlatformAdmin" WHERE id = v_pin) FOR UPDATE) q;
  IF v_n <> 1 THEN
    RAISE 'STOP-LOCK-USER: قفل ردیفی User پین = % (انتظار ۱).', v_n;
  END IF;
  -- (۳) ردیف‌های انتساب پین
  SELECT COUNT(*) INTO v_n FROM (SELECT a2.id FROM "AdminRoleAssignment" a2 WHERE a2."adminId" = v_pin FOR UPDATE) q;
  IF v_n < 1 THEN
    RAISE 'STOP-LOCK-ASSIGN: قفل ردیفی انتساب‌های پین = % (انتظار ≥۱).', v_n;
  END IF;
  -- (۴) ردیف نقش super_admin
  SELECT COUNT(*) INTO v_n FROM (SELECT r2.id FROM "AdminRole" r2 WHERE r2.key = 'super_admin' FOR UPDATE) q;
  IF v_n <> 1 THEN
    RAISE 'STOP-LOCK-ROLE: قفل ردیفی نقش super_admin = % (انتظار ۱).', v_n;
  END IF;

  -- ── ۶. بازبینی کامل پس از اخذ قفل‌ها ──
  SELECT COUNT(*) INTO v_n
    FROM "PlatformAdmin" p
    JOIN unnest(v_snap_ids, v_snap_sts, v_snap_ups) WITH ORDINALITY s(id, st, up, ord)
      ON s.id = p.id
   WHERE p.status::text = s.st AND p."updatedAt" = s.up;
  IF v_n <> 85 THEN
    RAISE 'STOP-SNAP-POST: تطبیق پس از قفل = % (انتظار ۸۵)؛ تغییر هم‌زمان = توقف کامل.', v_n;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM "PlatformAdmin" pa JOIN "User" u ON u.id = pa."userId"
                  WHERE pa.id = v_pin AND pa.status = 'ACTIVE' AND u.status = 'ACTIVE') THEN
    RAISE 'STOP-PIN-POST: شرایط پین پس از قفل برقرار نیست.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM "PlatformAdmin" pa
                  JOIN "AdminRoleAssignment" a ON a."adminId" = pa.id
                  JOIN "AdminRole" r ON r.id = a."roleId"
                 WHERE pa.id = v_pin AND r.key = 'super_admin') THEN
    RAISE 'STOP-PIN-ROLE-POST: انتساب super_admin پین پس از قفل برقرار نیست.';
  END IF;
  IF (SELECT COUNT(*) FROM "PlatformAdmin" WHERE id LIKE 'pa\_%' ESCAPE '\' AND status = 'DISABLED') <> 195 THEN
    RAISE 'STOP-LEGACY-POST: وضعیت ۱۹۵ ردیف Legacy پس از قفل تغییر کرده است.';
  END IF;

  -- ── ۶ب. گارد برابری دقیقِ کلید کامل (JSONB) مجموعهٔ انتساب‌های پین — Fail-Closed، پس از اخذ همهٔ قفل‌ها ──
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
           'id', a.id,
           'roleId', a."roleId",
           'assignedBy', a."assignedBy",
           'createdAt', to_char(a."createdAt", 'YYYY-MM-DD HH24:MI:SS.US')
         ) ORDER BY a.id), '[]'::jsonb)
    INTO v_asg_snap_post
    FROM "AdminRoleAssignment" a
   WHERE a."adminId" = v_pin;
  IF v_asg_snap_post IS DISTINCT FROM v_asg_snap_pre THEN
    RAISE 'STOP-PIN-ASSIGN-SET: ترکیب انتساب‌های پین تغییر کرده است (افزودن/حذف/تغییر/جایگزینی)؛ توقف کامل.';
  END IF;

  -- ── ۷. تغییر دقیقاً ۸۴ رکورد (به‌ازای هر ردیف: وضعیت + updatedAt همان Snapshot) ──
  UPDATE "PlatformAdmin" p
     SET status = 'DISABLED', "updatedAt" = v_op_ts
    FROM unnest(v_snap_ids, v_snap_ups) WITH ORDINALITY s(id, up, ord)
   WHERE s.id = p.id
     AND p.id <> v_pin
     AND p.status = 'ACTIVE'
     AND p."updatedAt" = s.up;
  GET DIAGNOSTICS v_n = ROW_COUNT;
  IF v_n <> 84 THEN
    RAISE 'STOP-FWD-COUNT: تعداد ردیف‌های تغییریافته = % (انتظار ۸۴).', v_n;
  END IF;

  -- ── ۸. الزام بازدارنده: ≥۱ Super فعال با User فعال ──
  IF (SELECT COUNT(DISTINCT pa.id) FROM "PlatformAdmin" pa
       JOIN "User" u ON u.id = pa."userId" AND u.status = 'ACTIVE'
       JOIN "AdminRoleAssignment" a ON a."adminId" = pa.id
       JOIN "AdminRole" r ON r.id = a."roleId" AND r.key = 'super_admin'
      WHERE pa.status = 'ACTIVE') < 1 THEN
    RAISE 'STOP-FWD-INV: الزام ≥۱ Super فعال با User فعال برقرار نیست.';
  END IF;

  -- ── ۹. پس‌شرط‌های کامل (شامل اثبات عدم تغییر خارج از محدوده) ──
  IF (SELECT COUNT(*) FROM "PlatformAdmin") <> 280
  OR (SELECT COUNT(*) FROM "PlatformAdmin" WHERE id = ANY(v_ids)) <> 85
  OR (SELECT COUNT(*) FROM "PlatformAdmin" WHERE id = ANY(v_ids) AND id <> v_pin AND status = 'DISABLED' AND "updatedAt" = v_op_ts) <> 84
  OR (SELECT COUNT(*) FROM "PlatformAdmin" WHERE id = v_pin AND status = 'ACTIVE' AND "updatedAt" = (SELECT up FROM unnest(v_snap_ids, v_snap_ups) x(id, up) WHERE id = v_pin)) <> 1
  OR (SELECT COUNT(*) FROM "PlatformAdmin" WHERE id LIKE 'pa\_%' ESCAPE '\' AND status = 'DISABLED' AND "updatedAt" = v_legacy_ts) <> 195
  OR (SELECT COUNT(*) FROM "PlatformAdmin" WHERE id LIKE 'pa\_%' ESCAPE '\' AND status = 'ACTIVE') <> 0 THEN
    RAISE 'STOP-FWD-POST: پس‌شرط‌های کلان نقض شده است (جمعبندی ۲۸۰ = ۸۴ + پین + ۱۹۵@Legacy).';
  END IF;
  RAISE NOTICE 'J5-FWD-OK: disabled=84, pin=1 active, total=280, legacy=195@%, op_ts=%', v_legacy_ts, v_op_ts;
END $$;
COMMIT;