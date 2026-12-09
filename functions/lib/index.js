"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.claimVerifiedAdReward = exports.moderateProject = exports.releaseProjectGuarantee = exports.chargeProjectFee = exports.requestWalletWithdrawal = exports.taypiPaymentWebhook = exports.createWalletTopup = void 0;
const https_1 = require("firebase-functions/v2/https");
const https_2 = require("firebase-functions/v2/https");
const params_1 = require("firebase-functions/params");
const admin = __importStar(require("firebase-admin"));
const node_crypto_1 = require("node:crypto");
admin.initializeApp();
const db = admin.firestore();
const TAYPI_SECRET = (0, params_1.defineSecret)('TAYPI_SECRET_KEY');
const TAYPI_PUBLIC = (0, params_1.defineSecret)('TAYPI_PUBLIC_KEY');
const TAYPI_WEBHOOK_SECRET = (0, params_1.defineSecret)('TAYPI_WEBHOOK_SECRET');
const TAYPI_CREATE_URL = process.env.TAYPI_CREATE_URL || 'https://sandbox.taypi.pe/api/v1/payments';
const TAYPI_API_PATH = process.env.TAYPI_API_PATH || '/api/v1/payments';
const AD_REWARD_SECRET = (0, params_1.defineSecret)('AD_REWARD_SECRET');
const cents = (v) => { if (typeof v !== 'number' || !Number.isInteger(v) || v <= 0)
    throw new https_1.HttpsError('invalid-argument', 'Monto inválido.'); return v; };
const assertAuth = (r) => { if (!r.auth)
    throw new https_1.HttpsError('unauthenticated', 'Inicia sesión.'); return r.auth.uid; };
const isAdminData = (d) => d?.rol === 4 || d?.rol === '4' || (Array.isArray(d?.roles) && d.roles.includes('admin'));
/** Crea la orden en servidor y devuelve QR. Nunca acredita saldo aquí. */
exports.createWalletTopup = (0, https_1.onCall)({ secrets: [TAYPI_SECRET, TAYPI_PUBLIC] }, async (req) => {
    const uid = assertAuth(req);
    const amountCents = cents(req.data?.amountCents);
    if (amountCents < 500 || amountCents > 1000000)
        throw new https_1.HttpsError('invalid-argument', 'Recarga mínima S/ 5 y máxima S/ 10,000.');
    const concept = String(req.data?.concept || 'Recarga de billetera').slice(0, 100);
    const topupId = (0, node_crypto_1.randomUUID)();
    const amount = (amountCents / 100).toFixed(2);
    const body = JSON.stringify({ amount: Number(amount), currency: 'PEN', description: concept, reference: topupId, qr_interoperable: true, expires_in: 900, metadata: { uid, topupId } });
    const timestamp = Math.floor(Date.now() / 1000).toString();
    const signature = (0, node_crypto_1.createHmac)('sha256', TAYPI_SECRET.value()).update(`${timestamp}\nPOST\n${TAYPI_API_PATH}\n${body}`).digest('hex');
    const response = await fetch(TAYPI_CREATE_URL, { method: 'POST', headers: { 'content-type': 'application/json', 'Authorization': `Bearer ${TAYPI_PUBLIC.value()}`, 'Taypi-Timestamp': timestamp, 'Taypi-Signature': signature, 'Idempotency-Key': topupId }, body });
    const payload = await response.json().catch(() => ({}));
    if (!response.ok)
        throw new https_1.HttpsError('failed-precondition', `Pasarela rechazó la solicitud (${response.status}).`);
    const paymentId = String(payload.payment_id ?? payload.id ?? '');
    const qrBase64 = String(payload.qr_base64 ?? payload.qr?.base64 ?? payload.qr_image_base64 ?? '');
    if (!paymentId || !qrBase64)
        throw new https_1.HttpsError('internal', 'La pasarela no devolvió payment_id y QR base64. Ajusta el adaptador al contrato real de tu cuenta TAYPI.');
    await db.collection('walletTopups').doc(topupId).create({ uid, amountCents, currency: 'PEN', concept, status: 'pending', provider: 'taypi', providerPaymentId: paymentId, createdAt: admin.firestore.FieldValue.serverTimestamp(), expiresAt: admin.firestore.Timestamp.fromMillis(Date.now() + 15 * 60 * 1000) });
    return { topupId, paymentId, amountCents, qrBase64, expiresAt: new Date(Date.now() + 15 * 60 * 1000).toISOString() };
});
/** Webhook HTTP: firma sobre rawBody y crédito idempotente por payment_id. */
exports.taypiPaymentWebhook = (0, https_2.onRequest)({ secrets: [TAYPI_WEBHOOK_SECRET] }, async (req, res) => {
    if (req.method !== 'POST') {
        res.status(405).send('Method not allowed');
        return;
    }
    const signature = String(req.header('Taypi-Signature') || '').replace(/^sha256=/, '');
    const raw = req.rawBody;
    const expected = (0, node_crypto_1.createHmac)('sha256', TAYPI_WEBHOOK_SECRET.value()).update(raw).digest();
    let received;
    try {
        received = Buffer.from(signature, 'hex');
    }
    catch {
        res.status(401).send('Invalid signature');
        return;
    }
    if (received.length !== expected.length || !(0, node_crypto_1.timingSafeEqual)(received, expected)) {
        res.status(401).send('Invalid signature');
        return;
    }
    const event = req.body || {};
    const paymentId = String(event.payment_id ?? event.id ?? '');
    const status = String(event.status ?? '').toLowerCase();
    if (!paymentId) {
        res.status(400).send('Missing payment_id');
        return;
    }
    if (!['paid', 'completed', 'succeeded'].includes(status)) {
        res.status(200).send('Ignored non-paid event');
        return;
    }
    try {
        const topupQuery = await db.collection('walletTopups').where('providerPaymentId', '==', paymentId).limit(1).get();
        if (topupQuery.empty) {
            res.status(404).send('Top-up not found');
            return;
        }
        const topupRef = topupQuery.docs[0].ref;
        const topup = topupQuery.docs[0].data();
        const paidCents = Math.round(Number(event.amount) * 100);
        if (String(event.currency || 'PEN').toUpperCase() !== 'PEN' || paidCents !== topup.amountCents) {
            res.status(400).send('Amount/currency mismatch');
            return;
        }
        await db.runTransaction(async (tx) => {
            const fresh = await tx.get(topupRef);
            if (!fresh.exists)
                throw new Error('Top-up missing');
            if (fresh.data().status === 'paid')
                return; // Reintento webhook: no duplica.
            const uid = String(fresh.data().uid);
            const userRef = db.collection('users').doc(uid);
            const ledgerRef = userRef.collection('walletTransactions').doc(`topup_${paymentId}`);
            const ledger = await tx.get(ledgerRef);
            if (ledger.exists) {
                tx.update(topupRef, { status: 'paid' });
                return;
            }
            tx.set(userRef, { walletBalanceCents: admin.firestore.FieldValue.increment(topup.amountCents), updatedAt: admin.firestore.FieldValue.serverTimestamp() }, { merge: true });
            tx.create(ledgerRef, { uid, type: 'recarga', tipo: 'recarga', amountCents: topup.amountCents, monto: topup.amountCents / 100, description: topup.concept || 'Recarga', descripcion: topup.concept || 'Recarga', method: String(event.payer_wallet || 'QR interoperable'), metodo: String(event.payer_wallet || 'QR interoperable'), status: 'completed', estado: 'completado', providerPaymentId: paymentId, createdAt: admin.firestore.FieldValue.serverTimestamp(), fecha: admin.firestore.FieldValue.serverTimestamp(), metadata: { topupId: fresh.id } });
            tx.update(topupRef, { status: 'paid', paidAt: admin.firestore.FieldValue.serverTimestamp(), webhookEventId: String(event.event_id ?? '') });
        });
        res.status(200).send('OK');
    }
    catch (e) {
        console.error('Webhook processing error', e);
        res.status(500).send('Retry');
    }
});
exports.requestWalletWithdrawal = (0, https_1.onCall)(async (req) => {
    const uid = assertAuth(req);
    const amountCents = cents(req.data?.amountCents);
    const bank = String(req.data?.bank || '').trim().slice(0, 80);
    const accountNumber = String(req.data?.accountNumber || '').trim().slice(0, 40);
    const accountHolder = String(req.data?.accountHolder || '').trim().slice(0, 100);
    if (!bank || !accountNumber || !accountHolder)
        throw new https_1.HttpsError('invalid-argument', 'Completa los datos bancarios.');
    const userRef = db.collection('users').doc(uid);
    const withdrawalRef = db.collection('walletWithdrawals').doc();
    const ledgerRef = userRef.collection('walletTransactions').doc(`withdrawal_${withdrawalRef.id}`);
    await db.runTransaction(async (tx) => {
        const user = await tx.get(userRef);
        const balance = Number(user.data()?.walletBalanceCents || 0);
        if (balance < amountCents)
            throw new https_1.HttpsError('failed-precondition', 'Saldo disponible insuficiente.');
        tx.update(userRef, { walletBalanceCents: balance - amountCents, walletPendingWithdrawalCents: admin.firestore.FieldValue.increment(amountCents), updatedAt: admin.firestore.FieldValue.serverTimestamp() });
        tx.create(withdrawalRef, { uid, amountCents, bank, accountNumber, accountHolder, status: 'pending', createdAt: admin.firestore.FieldValue.serverTimestamp() });
        tx.create(ledgerRef, { uid, type: 'retiro', tipo: 'retiro', amountCents, monto: amountCents / 100, description: 'Solicitud de retiro', descripcion: 'Solicitud de retiro', method: bank, metodo: bank, status: 'pending', estado: 'pendiente', createdAt: admin.firestore.FieldValue.serverTimestamp(), fecha: admin.firestore.FieldValue.serverTimestamp(), metadata: { withdrawalId: withdrawalRef.id } });
    });
    return { withdrawalId: withdrawalRef.id, status: 'pending' };
});
exports.chargeProjectFee = (0, https_1.onCall)(async (req) => {
    const uid = assertAuth(req);
    const jobAmountCents = cents(req.data?.jobAmountCents);
    const projectId = String(req.data?.projectId || '');
    if (!projectId)
        throw new https_1.HttpsError('invalid-argument', 'projectId requerido.');
    const commissionCents = Math.round(jobAmountCents * 0.05);
    const igvCents = Math.round(commissionCents * 0.18);
    const total = commissionCents + igvCents;
    const userRef = db.collection('users').doc(uid);
    const projectRef = db.collection('projects').doc(projectId);
    const ledgerRef = userRef.collection('walletTransactions').doc(`fee_${projectId}`);
    await db.runTransaction(async (tx) => { const [u, p, l] = await Promise.all([tx.get(userRef), tx.get(projectRef), tx.get(ledgerRef)]); if (!p.exists)
        throw new https_1.HttpsError('not-found', 'Proyecto no encontrado.'); if (p.data()?.providerId !== uid)
        throw new https_1.HttpsError('permission-denied', 'No eres el proveedor asignado.'); if (p.data()?.status !== 'completed')
        throw new https_1.HttpsError('failed-precondition', 'El trabajo debe estar completado.'); if (l.exists)
        return; const balance = Number(u.data()?.walletBalanceCents || 0); if (balance < total)
        throw new https_1.HttpsError('failed-precondition', 'Saldo insuficiente para la comisión.'); tx.update(userRef, { walletBalanceCents: balance - total, updatedAt: admin.firestore.FieldValue.serverTimestamp() }); tx.create(ledgerRef, { uid, type: 'comision', tipo: 'comision', amountCents: total, monto: total / 100, description: 'Comisión por trabajo (5% + IGV)', descripcion: 'Comisión por trabajo (5% + IGV)', status: 'completed', estado: 'completado', createdAt: admin.firestore.FieldValue.serverTimestamp(), fecha: admin.firestore.FieldValue.serverTimestamp(), metadata: { projectId, jobAmountCents, commissionCents, igvCents, jobAmount: jobAmountCents / 100, commission: commissionCents / 100, igv: igvCents / 100, igvRate: 0.18, commissionRate: 0.05 } }); });
    return { commissionCents, igvCents, totalCents: total };
});
exports.releaseProjectGuarantee = (0, https_1.onCall)(async (req) => {
    const uid = assertAuth(req);
    const projectId = String(req.data?.projectId || '');
    if (!projectId)
        throw new https_1.HttpsError('invalid-argument', 'projectId requerido.');
    const projectRef = db.collection('projects').doc(projectId);
    const userRef = db.collection('users').doc(uid);
    const ledgerRef = userRef.collection('walletTransactions').doc(`release_${projectId}`);
    await db.runTransaction(async (tx) => { const [p, u, l] = await Promise.all([tx.get(projectRef), tx.get(userRef), tx.get(ledgerRef)]); if (!p.exists || p.data()?.providerId !== uid || p.data()?.status !== 'completed')
        throw new https_1.HttpsError('permission-denied', 'Trabajo no completado o proveedor no autorizado.'); if (l.exists)
        return; const amount = cents(Number(p.data()?.guaranteeAmountCents || 0)); const guarantee = Number(u.data()?.walletGuaranteeCents || 0); if (guarantee < amount)
        throw new https_1.HttpsError('failed-precondition', 'Saldo en garantía insuficiente.'); tx.update(userRef, { walletGuaranteeCents: guarantee - amount, walletBalanceCents: admin.firestore.FieldValue.increment(amount), updatedAt: admin.firestore.FieldValue.serverTimestamp() }); tx.create(ledgerRef, { uid, type: 'liberacion', tipo: 'liberacion', amountCents: amount, monto: amount / 100, description: 'Liberación de saldo en garantía', descripcion: 'Liberación de saldo en garantía', status: 'completed', estado: 'completado', createdAt: admin.firestore.FieldValue.serverTimestamp(), fecha: admin.firestore.FieldValue.serverTimestamp(), metadata: { projectId } }); });
    return { ok: true };
});
/** Moderación centralizada: el backend fija hora de publicación y vencimiento exactos. */
exports.moderateProject = (0, https_1.onCall)(async (req) => {
    const uid = assertAuth(req);
    const projectId = String(req.data?.projectId || '');
    const action = String(req.data?.action || '');
    if (!projectId || !['publish', 'reject'].includes(action))
        throw new https_1.HttpsError('invalid-argument', 'Solicitud de moderación inválida.');
    const user = await db.collection('users').doc(uid).get();
    const data = user.data();
    const adminUser = isAdminData(data);
    const moderator = Array.isArray(data?.roles) && data.roles.includes('moderador');
    if (!adminUser && !moderator)
        throw new https_1.HttpsError('permission-denied', 'Se requiere admin, rol 4 o moderador.');
    const ref = db.collection('projects').doc(projectId);
    const snap = await ref.get();
    if (!snap.exists)
        throw new https_1.HttpsError('not-found', 'Proyecto no encontrado.');
    if (snap.data()?.status !== 'pending_review')
        throw new https_1.HttpsError('failed-precondition', 'El proyecto ya fue moderado.');
    if (action === 'publish')
        await ref.update({ status: 'published', publishedAt: admin.firestore.FieldValue.serverTimestamp(), expiresAt: admin.firestore.Timestamp.fromMillis(Date.now() + 24 * 60 * 60 * 1000), moderatedBy: uid, updatedAt: admin.firestore.FieldValue.serverTimestamp() });
    else
        await ref.update({ status: 'rejected', moderatedBy: uid, updatedAt: admin.firestore.FieldValue.serverTimestamp() });
    return { ok: true, status: action === 'publish' ? 'published' : 'rejected' };
});
/** Recompensa solo si el proveedor de anuncios emitió un token verificable. */
exports.claimVerifiedAdReward = (0, https_1.onCall)({ secrets: [AD_REWARD_SECRET] }, async (req) => {
    const uid = assertAuth(req);
    const token = String(req.data?.impressionToken || '');
    if (!token)
        throw new https_1.HttpsError('invalid-argument', 'Falta token de impresión validado.');
    // Sustituye este adaptador por la verificación SSV oficial de tu red de anuncios.
    // Nunca aceptes un simple temporizador ni un token generado por Flutter.
    const parts = token.split('.');
    if (parts.length !== 2)
        throw new https_1.HttpsError('permission-denied', 'Token publicitario inválido.');
    const [payload, sig] = parts;
    const expected = (0, node_crypto_1.createHmac)('sha256', AD_REWARD_SECRET.value()).update(payload).digest('hex');
    if (sig !== expected)
        throw new https_1.HttpsError('permission-denied', 'Firma de anuncio inválida.');
    const decoded = JSON.parse(Buffer.from(payload, 'base64url').toString('utf8'));
    if (decoded.uid !== uid || decoded.verified !== true)
        throw new https_1.HttpsError('permission-denied', 'Impresión no verificada.');
    const now = new Date();
    const day = now.toISOString().slice(0, 10);
    const rewardRef = db.collection('users').doc(uid).collection('adRewards').doc(day);
    const userRef = db.collection('users').doc(uid);
    const ledgerRef = userRef.collection('walletTransactions').doc(`reward_${day}_${String(decoded.impressionId)}`);
    await db.runTransaction(async (tx) => { const [r, l] = await Promise.all([tx.get(rewardRef), tx.get(ledgerRef)]); if (l.exists)
        return; const count = Number(r.data()?.count || 0); if (count >= 5)
        throw new https_1.HttpsError('resource-exhausted', 'Límite diario de 5 videos alcanzado.'); tx.set(rewardRef, { count: count + 1, updatedAt: admin.firestore.FieldValue.serverTimestamp() }, { merge: true }); tx.update(userRef, { walletBalanceCents: admin.firestore.FieldValue.increment(500), updatedAt: admin.firestore.FieldValue.serverTimestamp() }); tx.create(ledgerRef, { uid, type: 'recompensa', tipo: 'recompensa', amountCents: 500, monto: 5, description: 'Recompensa por video publicitario', descripcion: 'Recompensa por video publicitario', status: 'completed', estado: 'completado', createdAt: admin.firestore.FieldValue.serverTimestamp(), fecha: admin.firestore.FieldValue.serverTimestamp(), metadata: { day, impressionId: decoded.impressionId } }); });
    return { creditedCents: 500 };
});
