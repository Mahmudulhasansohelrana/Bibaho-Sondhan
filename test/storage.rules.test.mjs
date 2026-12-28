import { readFile } from 'node:fs/promises';
import { before, after, test } from 'node:test';
import assert from 'node:assert/strict';
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from '@firebase/rules-unit-testing';
import { doc, setDoc } from 'firebase/firestore';
import { ref, uploadBytes, getMetadata } from 'firebase/storage';

const projectId = 'demo-bibaho-sondhan';
const adminUid = 'EHNdVKDFHIWyTvMgZ1AGAzz5OAn2';
let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId,
    firestore: { rules: await readFile('firestore.rules', 'utf8') },
    storage: { rules: await readFile('storage.rules', 'utf8') },
  });
});

after(async () => { await env.cleanup(); });

async function seedChat(path, data) {
  await env.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), path), data);
  });
}

async function seedImage(path) {
  await env.withSecurityRulesDisabled(async context => {
    await uploadBytes(ref(context.storage(), path), image, {
      contentType: 'image/png',
    });
  });
}

const directChat = {
  participants: ['member-a', 'member-b'],
  requesterUid: 'member-a',
  targetUid: 'member-b',
  directContactRequestId: 'chat-1',
  status: 'active',
  adminCanReadMessages: false,
};
const mediationChat = {
  participants: ['member-a', 'member-b', adminUid],
  requesterUid: 'member-a',
  targetUid: 'member-b',
  adminUid,
  contactRequestId: 'mediation-1',
  type: 'mediation',
  status: 'active',
};
const image = new Uint8Array([137, 80, 78, 71]);

test('direct-chat participants can upload and read their private images', async () => {
  await seedChat('direct_chats/chat-1', directChat);
  const storage = env.authenticatedContext('member-a').storage();
  const imageRef = ref(storage, 'chat_media/direct/chat-1/member-a/photo.png');
  await assertSucceeds(uploadBytes(imageRef, image, { contentType: 'image/png' }));
  await assertSucceeds(getMetadata(imageRef));
});

test('admin cannot read or upload direct-chat images', async () => {
  await seedChat('direct_chats/chat-1', directChat);
  const path = 'chat_media/direct/chat-1/member-a/photo.png';
  await seedImage(path);
  const storage = env.authenticatedContext(adminUid).storage();
  const imageRef = ref(storage, path);
  await assertFails(getMetadata(imageRef));
  await assertFails(uploadBytes(imageRef, image, { contentType: 'image/png' }));
});

test('unrelated member cannot read or upload direct-chat images', async () => {
  await seedChat('direct_chats/chat-1', directChat);
  const path = 'chat_media/direct/chat-1/member-a/photo.png';
  await seedImage(path);
  const storage = env.authenticatedContext('member-c').storage();
  const imageRef = ref(storage, path);
  await assertFails(getMetadata(imageRef));
  await assertFails(uploadBytes(imageRef, image, { contentType: 'image/png' }));
});

test('a blocked member cannot access direct-chat images', async () => {
  await seedChat('direct_chats/chat-1', directChat);
  await env.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), 'users/member-b/blocked/member-a'), {
      blockedUid: 'member-a',
    });
  });
  const storage = env.authenticatedContext('member-a').storage();
  const imageRef = ref(storage, 'chat_media/direct/chat-1/member-a/photo.png');
  await assertFails(uploadBytes(imageRef, image, { contentType: 'image/png' }));
});

test('mediation participants including admin can upload and read mediation images', async () => {
  await seedChat('mediation_chats/mediation-1', mediationChat);
  const storage = env.authenticatedContext(adminUid).storage();
  const imageRef = ref(storage, 'chat_media/mediation/mediation-1/' + adminUid + '/photo.png');
  await assertSucceeds(uploadBytes(imageRef, image, { contentType: 'image/png' }));
  await assertSucceeds(getMetadata(imageRef));
});

test('chat image uploads reject files larger than 5 MB and non-images', async () => {
  await seedChat('direct_chats/chat-1', directChat);
  const storage = env.authenticatedContext('member-a').storage();
  const largeRef = ref(storage, 'chat_media/direct/chat-1/member-a/large.png');
  await assertFails(uploadBytes(largeRef, new Uint8Array(5 * 1024 * 1024 + 1), {
    contentType: 'image/png',
  }));
  const textRef = ref(storage, 'chat_media/direct/chat-1/member-a/file.txt');
  await assertFails(uploadBytes(textRef, image, { contentType: 'text/plain' }));
});
