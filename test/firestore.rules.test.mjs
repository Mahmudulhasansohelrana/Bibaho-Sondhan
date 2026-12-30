import { readFile } from 'node:fs/promises';
import { before, after, test } from 'node:test';
import assert from 'node:assert/strict';
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from '@firebase/rules-unit-testing';
import { doc, setDoc, updateDoc, getDoc, serverTimestamp } from 'firebase/firestore';

const projectId = 'demo-bibaho-sondhan';
const adminUid = 'EHNdVKDFHIWyTvMgZ1AGAzz5OAn2';
let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId,
    firestore: { rules: await readFile('firestore.rules', 'utf8') },
  });
});

after(async () => { await env.cleanup(); });

async function seed(path, data) {
  await env.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), path), data);
  });
}

const now = serverTimestamp();
const requestBase = {
  requesterUid: 'member-a',
  targetUid: 'member-b',
  targetName: 'Member B',
  profession: 'চাকরিজীবী',
  fee: 100,
  paymentStatus: 'pending',
  paymentMethod: null,
  paymentTrxId: null,
  recipientConsent: false,
  status: 'awaiting_payment',
  createdAt: now,
  updatedAt: now,
};

test('recipient can give free consent without making a payment', async () => {
  await seed('contact_requests/member-b_member-a', requestBase);
  const db = env.authenticatedContext('member-b').firestore();
  await assertSucceeds(updateDoc(doc(db, 'contact_requests/member-b_member-a'), {
    recipientConsent: true,
    recipientConsentAt: serverTimestamp(),
    recipientRejected: false,
    updatedAt: serverTimestamp(),
  }));
});

test('recipient cannot submit a consent payment', async () => {
  await seed('contact_requests/member-b_member-a', requestBase);
  const db = env.authenticatedContext('member-b').firestore();
  await assertFails(updateDoc(doc(db, 'contact_requests/member-b_member-a'), {
    consentPaymentTrxId: 'ABC123',
    consentPaymentMethod: 'বিকাশ',
    updatedAt: serverTimestamp(),
  }));
});

test('requester can submit their own mediation payment', async () => {
  await seed('contact_requests/member-b_member-a', requestBase);
  const db = env.authenticatedContext('member-a').firestore();
  await assertSucceeds(updateDoc(doc(db, 'contact_requests/member-b_member-a'), {
    paymentStatus: 'payment_submitted',
    paymentMethod: 'বিকাশ',
    paymentTrxId: 'BAH689196S',
    paymentSubmittedAt: serverTimestamp(),
    status: 'payment_submitted',
    updatedAt: serverTimestamp(),
  }));
});


test('requester cannot submit a malformed payment TrxID', async () => {
  await seed('contact_requests/member-b_member-a', requestBase);
  const db = env.authenticatedContext('member-a').firestore();
  await assertFails(updateDoc(doc(db, 'contact_requests/member-b_member-a'), {
    paymentStatus: 'payment_submitted',
    paymentMethod: 'বিকাশ',
    paymentTrxId: 'TXN123',
    paymentSubmittedAt: serverTimestamp(),
    status: 'payment_submitted',
    updatedAt: serverTimestamp(),
  }));
});

test('mediation chat cannot be created before verified payment and consent', async () => {
  await seed('contact_requests/member-b_member-a', requestBase);
  const db = env.authenticatedContext(adminUid).firestore();
  await assertFails(setDoc(doc(db, 'mediation_chats/member-b_member-a'), {
    contactRequestId: 'member-b_member-a',
    participants: ['member-a', 'member-b', adminUid],
    requesterUid: 'member-a',
    targetUid: 'member-b',
    adminUid,
    type: 'mediation',
    status: 'active',
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  }));
});

test('admin can create mediation chat after payment verification and consent', async () => {
  await seed('contact_requests/member-b_member-a', {
    ...requestBase,
    paymentStatus: 'verified',
    recipientConsent: true,
    recipientRejected: false,
    status: 'awaiting_recipient',
  });
  const db = env.authenticatedContext(adminUid).firestore();
  await assertSucceeds(setDoc(doc(db, 'mediation_chats/member-b_member-a'), {
    contactRequestId: 'member-b_member-a',
    participants: ['member-a', 'member-b', adminUid],
    requesterUid: 'member-a',
    targetUid: 'member-b',
    adminUid,
    type: 'mediation',
    status: 'active',
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  }));
});

test('admin cannot read direct chat messages', async () => {
  await seed('direct_chats/request-1', {
    participants: ['member-a', 'member-b'],
    requesterUid: 'member-a',
    targetUid: 'member-b',
    directContactRequestId: 'request-1',
    status: 'active',
    adminCanReadMessages: false,
  });
  await seed('direct_chats/request-1/messages/message-1', {
    senderUid: 'member-a', type: 'text', text: 'private', createdAt: new Date(),
  });
  const db = env.authenticatedContext(adminUid).firestore();
  await assertFails(getDoc(doc(db, 'direct_chats/request-1/messages/message-1')));
});


test('blocked direct-chat participants cannot read or send messages', async () => {
  await seed('direct_chats/request-1', {
    participants: ['member-a', 'member-b'],
    requesterUid: 'member-a',
    targetUid: 'member-b',
    directContactRequestId: 'request-1',
    status: 'active',
    adminCanReadMessages: false,
  });
  await seed('users/member-a/blocked/member-b', {
    blockedUid: 'member-b',
    source: 'direct_chat',
    createdAt: new Date(),
  });
  await seed('direct_chats/request-1/messages/message-1', {
    senderUid: 'member-a',
    type: 'text',
    text: 'private',
    createdAt: new Date(),
  });

  const db = env.authenticatedContext('member-b').firestore();
  await assertFails(getDoc(doc(db, 'direct_chats/request-1/messages/message-1')));
  await assertFails(setDoc(doc(db, 'direct_chats/request-1/messages/message-2'), {
    senderUid: 'member-b',
    type: 'text',
    text: 'blocked',
    createdAt: serverTimestamp(),
  }));
});

test('direct chat activation is denied when either participant blocked the other', async () => {
  await seed('direct_contact_requests/request-1', {
    requesterUid: 'member-a',
    targetUid: 'member-b',
    paymentStatus: 'verified',
    recipientConsent: true,
    recipientRejected: false,
  });
  await seed('users/member-b/blocked/member-a', {
    blockedUid: 'member-a',
    source: 'direct_chat',
    createdAt: new Date(),
  });
  const db = env.authenticatedContext(adminUid).firestore();
  await assertFails(setDoc(doc(db, 'direct_chats/request-1'), {
    participants: ['member-a', 'member-b'],
    requesterUid: 'member-a',
    targetUid: 'member-b',
    directContactRequestId: 'request-1',
    status: 'active',
    adminCanReadMessages: false,
  }));
});

test('member can create their own block record including source metadata', async () => {
  const db = env.authenticatedContext('member-c').firestore();
  await assertSucceeds(setDoc(doc(db, 'users/member-c/blocked/member-d'), {
    blockedUid: 'member-d',
    source: 'direct_chat',
    createdAt: serverTimestamp(),
  }));
});

test('member can create an account deletion request with the required createdAt timestamp', async () => {
  const db = env.authenticatedContext('member-delete').firestore();
  await assertSucceeds(setDoc(doc(db, 'account_deletion_requests/member-delete'), {
    userId: 'member-delete',
    status: 'pending',
    createdAt: serverTimestamp(),
    requestedAt: serverTimestamp(),
  }));
});

test('account deletion request without createdAt is denied', async () => {
  const db = env.authenticatedContext('member-delete-missing').firestore();
  await assertFails(setDoc(doc(db, 'account_deletion_requests/member-delete-missing'), {
    userId: 'member-delete-missing',
    status: 'pending',
    requestedAt: serverTimestamp(),
  }));
});
