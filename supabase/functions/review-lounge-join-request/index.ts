import { createClient } from 'npm:@supabase/supabase-js@2.49.8';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const url = Deno.env.get('SUPABASE_URL')!;
const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const resendApiKey = Deno.env.get('RESEND_API_KEY') ?? '';
const fromEmail = Deno.env.get('JOIN_REQUEST_FROM_EMAIL') ?? 'KAZMO <onboarding@resend.dev>';
const defaultDashboardUrl = Deno.env.get('DASHBOARD_URL') ?? 'https://kazmo.app/login';

const service = createClient(url, serviceKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

function escapeHtml(value: string): string {
  return value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
}

function jsonResponse(body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

async function sendDecisionEmail(payload: {
  to: string;
  subject: string;
  html: string;
}): Promise<'sent' | 'failed' | 'not_configured'> {
  if (!resendApiKey.trim()) return 'not_configured';
  try {
    const res = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${resendApiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        from: fromEmail,
        to: [payload.to],
        subject: payload.subject,
        html: payload.html,
      }),
    });
    return res.ok ? 'sent' : 'failed';
  } catch {
    return 'failed';
  }
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });
  if (req.method !== 'POST') return jsonResponse({ error: 'method_not_allowed' }, 405);

  const authHeader = req.headers.get('Authorization') ?? '';
  if (!authHeader.startsWith('Bearer ')) {
    return jsonResponse({ error: 'unauthorized' }, 401);
  }

  const token = authHeader.replace(/^Bearer\s+/i, '');
  const { data: userData, error: userErr } = await service.auth.getUser(token);
  if (userErr || !userData.user) {
    return jsonResponse({ error: 'unauthorized' }, 401);
  }

  const caller = createClient(url, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
    global: { headers: { Authorization: authHeader } },
  });
  const { data: isSuperAdmin, error: roleErr } = await caller.rpc('is_super_admin');
  if (roleErr || isSuperAdmin !== true) {
    return jsonResponse({ error: 'forbidden' }, 403);
  }

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return jsonResponse({ error: 'invalid_json' }, 400);
  }

  const requestId = String(body.request_id ?? '').trim();
  const action = String(body.action ?? '').trim();
  if (!requestId || !['approve', 'reject'].includes(action)) {
    return jsonResponse({ error: 'invalid_parameters' }, 400);
  }

  const { data: joinReq, error: reqErr } = await service
    .from('lounge_join_requests')
    .select('*')
    .eq('id', requestId)
    .maybeSingle();

  if (reqErr || !joinReq) {
    return jsonResponse({ error: 'request_not_found' }, 404);
  }
  if (joinReq.status !== 'pending') {
    return jsonResponse({ error: 'request_already_reviewed', status: joinReq.status }, 409);
  }

  const dashboardUrl = String(body.dashboard_url ?? defaultDashboardUrl).trim() || defaultDashboardUrl;

  if (action === 'reject') {
    const reason = String(body.rejection_reason ?? '').trim();
    if (reason.length < 3) {
      return jsonResponse({ error: 'rejection_reason_required' }, 400);
    }

    const safeOwnerName = escapeHtml(String(joinReq.owner_name ?? ''));
    const safeLoungeName = escapeHtml(String(joinReq.lounge_name ?? ''));
    const safeReason = escapeHtml(reason);

    const emailStatus = await sendDecisionEmail({
      to: joinReq.email,
      subject: 'KAZMO — تحديث بخصوص طلب انضمام صالتك',
      html: `
        <div dir="rtl" style="font-family: Arial, sans-serif; line-height: 1.7;">
          <h2>مرحبًا ${safeOwnerName}</h2>
          <p>نشكرك على رغبتك في الانضمام إلى <strong>KAZMO</strong> بصالتك <strong>${safeLoungeName}</strong>.</p>
          <p>للأسف لم يتم قبول الطلب في الوقت الحالي للسبب التالي:</p>
          <blockquote style="background:#f5f5f5;padding:12px;border-right:4px solid #e11d48;">${safeReason}</blockquote>
          <p>يمكنك تعديل البيانات وإعادة إرسال طلب انضمام جديد في أي وقت.</p>
        </div>
      `,
    });

    const { error: updateErr } = await service
      .from('lounge_join_requests')
      .update({
        status: 'rejected',
        rejection_reason: reason,
        reviewed_by: userData.user.id,
        reviewed_at: new Date().toISOString(),
        email_status: emailStatus,
      })
      .eq('id', requestId);

    if (updateErr) return jsonResponse({ error: 'update_failed' }, 500);
    return jsonResponse({ ok: true, status: 'rejected', email_status: emailStatus });
  }

  // Approve flow
  const tempPassword = String(body.default_password ?? '').trim();
  if (tempPassword.length < 8) {
    return jsonResponse({ error: 'password_too_short' }, 400);
  }

  const { data: createdAuth, error: authCreateErr } = await service.auth.admin.createUser({
    email: joinReq.email,
    password: tempPassword,
    email_confirm: true,
    user_metadata: { full_name: joinReq.owner_name },
  });

  if (authCreateErr || !createdAuth.user?.id) {
    const duplicate = /already|registered|exists/i.test(authCreateErr?.message ?? '');
    return jsonResponse({ error: duplicate ? 'email_already_exists' : 'owner_creation_failed' }, duplicate ? 409 : 500);
  }

  const ownerId = createdAuth.user.id;
  const { data: finalized, error: finalizeErr } = await service.rpc('finalize_owner_lounge_provisioning_v2', {
    p_actor_id: userData.user.id,
    p_owner_id: ownerId,
    p_owner_name: joinReq.owner_name,
    p_lounge_name: joinReq.lounge_name,
    p_city: joinReq.city ?? null,
    p_address: joinReq.address ?? null,
    p_phone: joinReq.phone ?? null,
    p_owner_phone: joinReq.phone ?? null,
  });

  if (finalizeErr || finalized?.success !== true) {
    console.error('Owner provisioning requires recovery', ownerId, finalizeErr?.message ?? 'unconfirmed');
    return jsonResponse({ error: 'provisioning_failed', owner_id: ownerId }, 500);
  }

  const createdLoungeId =
    typeof finalized === 'string'
      ? finalized
      : (finalized as { lounge_id?: string } | null)?.lounge_id ?? null;

  const safeOwnerName = escapeHtml(String(joinReq.owner_name ?? ''));
  const safeLoungeName = escapeHtml(String(joinReq.lounge_name ?? ''));
  const safeDashboardUrl = escapeHtml(dashboardUrl);
  const safeEmail = escapeHtml(String(joinReq.email ?? ''));
  const safePassword = escapeHtml(tempPassword);

  const emailStatus = await sendDecisionEmail({
    to: joinReq.email,
    subject: 'KAZMO — تمت الموافقة على انضمام صالتك!',
    html: `
      <div dir="rtl" style="font-family: Arial, sans-serif; line-height: 1.7;">
        <h2>أهلًا بك في KAZMO يا ${safeOwnerName}!</h2>
        <p>تمت الموافقة على طلب انضمام صالتك <strong>${safeLoungeName}</strong> بنجاح.</p>
        <p>يمكنك الآن تسجيل الدخول إلى لوحة التحكم باستخدام البيانات التالية:</p>
        <ul>
          <li><strong>رابط لوحة التحكم:</strong> <a href="${safeDashboardUrl}">${safeDashboardUrl}</a></li>
          <li><strong>البريد الإلكتروني:</strong> ${safeEmail}</li>
          <li><strong>كلمة المرور الافتراضية:</strong> <code>${safePassword}</code></li>
        </ul>
        <p>عند دخولك لأول مرة ستجد دليل الإعداد والكتالوج التفاعلي لشرح كل تفاصيل لوحة التحكم قبل بدء التشغيل.</p>
        <p>ننصحك بتغيير كلمة المرور بعد أول تسجيل دخول.</p>
      </div>
    `,
  });

  await service
    .from('lounge_join_requests')
    .update({
      status: 'approved',
      reviewed_by: userData.user.id,
      reviewed_at: new Date().toISOString(),
      created_owner_id: ownerId,
      created_lounge_id: createdLoungeId,
      email_status: emailStatus,
    })
    .eq('id', requestId);

  return jsonResponse({
    ok: true,
    status: 'approved',
    owner_id: ownerId,
    lounge_id: createdLoungeId,
    email_status: emailStatus,
  });
});
