// Security rules tests. Run with: npm run test:emulator
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Bytes,
  Timestamp,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  collection,
  serverTimestamp,
  setDoc,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

const HOUSE = 'house1';
const CODE = 'K7P2QX9M';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-brisk',
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
});

after(() => env.cleanup());

beforeEach(() => env.clearFirestore());

const db = (uid) => (uid ? env.authenticatedContext(uid) : env.unauthenticatedContext()).firestore();

/** Seeds a household with `ana` as member and one car, bypassing the rules. */
async function seed() {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const fs = ctx.firestore();
    await setDoc(doc(fs, 'households', HOUSE), {
      name: 'Casa',
      joinCode: CODE,
      createdAt: Timestamp.now(),
      createdBy: 'ana',
    });
    await setDoc(doc(fs, 'joinCodes', CODE), { householdId: HOUSE });
    await setDoc(doc(fs, `households/${HOUSE}/members/ana`), {
      displayName: 'Ana',
      joinCode: CODE,
      joinedAt: Timestamp.now(),
    });
    await setDoc(doc(fs, `households/${HOUSE}/cars/car1`), {
      name: 'Sedan',
      intervalDays: 3,
      lastStartedAt: null,
      lastStartedBy: null,
      lastStartId: null,
      createdAt: Timestamp.now(),
    });
  });
}

function createHouseholdBatch(fs, uid, { code = 'AAAABBBB', id = 'new1', name = 'Mi casa' } = {}) {
  const batch = writeBatch(fs);
  batch.set(doc(fs, 'households', id), {
    name,
    joinCode: code,
    createdAt: serverTimestamp(),
    createdBy: uid,
  });
  batch.set(doc(fs, 'joinCodes', code), { householdId: id });
  batch.set(doc(fs, `households/${id}/members/${uid}`), {
    displayName: 'Creator',
    joinCode: code,
    joinedAt: serverTimestamp(),
  });
  return batch;
}

describe('creating a household', () => {
  test('a signed-in user creates a household, its code and membership atomically', async () => {
    await assertSucceeds(createHouseholdBatch(db('ana'), 'ana').commit());
  });

  test('signed-out users cannot create households', async () => {
    await assertFails(createHouseholdBatch(db(null), 'ana').commit());
  });

  test('cannot create a household on behalf of someone else', async () => {
    const fs = db('ana');
    const batch = createHouseholdBatch(fs, 'ana');
    batch.set(doc(fs, 'households', 'new1'), {
      name: 'Mi casa',
      joinCode: 'AAAABBBB',
      createdAt: serverTimestamp(),
      createdBy: 'luis',
    });
    await assertFails(batch.commit());
  });

  test('rejects malformed join codes', async () => {
    await assertFails(createHouseholdBatch(db('ana'), 'ana', { code: 'AAAA0000' }).commit());
  });

  test('cannot take over an existing join code', async () => {
    await seed();
    await assertFails(createHouseholdBatch(db('mallory'), 'mallory', { code: CODE }).commit());
  });
});

describe('joining', () => {
  beforeEach(seed);

  test('anyone signed in can look up a code by exact id', async () => {
    const snap = await assertSucceeds(getDoc(doc(db('luis'), 'joinCodes', CODE)));
    if (snap.data().householdId !== HOUSE) throw new Error('wrong household');
  });

  test('join codes cannot be listed', async () => {
    await assertFails(getDocs(collection(db('luis'), 'joinCodes')));
  });

  test('a user with the current code can join', async () => {
    await assertSucceeds(
      setDoc(doc(db('luis'), `households/${HOUSE}/members/luis`), {
        displayName: 'Luis',
        joinCode: CODE,
        joinedAt: serverTimestamp(),
      }),
    );
  });

  test('a wrong code is rejected', async () => {
    await assertFails(
      setDoc(doc(db('luis'), `households/${HOUSE}/members/luis`), {
        displayName: 'Luis',
        joinCode: 'ZZZZZZZZ',
        joinedAt: serverTimestamp(),
      }),
    );
  });

  test('cannot add someone else as a member', async () => {
    await assertFails(
      setDoc(doc(db('luis'), `households/${HOUSE}/members/eve`), {
        displayName: 'Eve',
        joinCode: CODE,
        joinedAt: serverTimestamp(),
      }),
    );
  });
});

describe('household privacy', () => {
  beforeEach(seed);

  test('members read the household, members and cars', async () => {
    const fs = db('ana');
    await assertSucceeds(getDoc(doc(fs, 'households', HOUSE)));
    await assertSucceeds(getDocs(collection(fs, `households/${HOUSE}/members`)));
    await assertSucceeds(getDocs(collection(fs, `households/${HOUSE}/cars`)));
  });

  test('outsiders read nothing', async () => {
    const fs = db('eve');
    await assertFails(getDoc(doc(fs, 'households', HOUSE)));
    await assertFails(getDocs(collection(fs, `households/${HOUSE}/members`)));
    await assertFails(getDocs(collection(fs, `households/${HOUSE}/cars`)));
    await assertFails(getDocs(collection(fs, 'households')));
  });

  test('outsiders cannot write cars', async () => {
    await assertFails(updateDoc(doc(db('eve'), `households/${HOUSE}/cars/car1`), { name: 'Hacked' }));
  });

  test('households cannot be deleted', async () => {
    await assertFails(deleteDoc(doc(db('ana'), 'households', HOUSE)));
  });
});

describe('rotating the code', () => {
  beforeEach(seed);

  test('a member replaces the code atomically', async () => {
    const fs = db('ana');
    const batch = writeBatch(fs);
    batch.update(doc(fs, 'households', HOUSE), { joinCode: 'NEWCDDE2' });
    batch.set(doc(fs, 'joinCodes', 'NEWCDDE2'), { householdId: HOUSE });
    batch.delete(doc(fs, 'joinCodes', CODE));
    await assertSucceeds(batch.commit());
  });

  test('outsiders cannot rotate the code', async () => {
    const fs = db('eve');
    const batch = writeBatch(fs);
    batch.update(doc(fs, 'households', HOUSE), { joinCode: 'EVEEEEEE' });
    batch.set(doc(fs, 'joinCodes', 'EVEEEEEE'), { householdId: HOUSE });
    await assertFails(batch.commit());
  });

  test('members cannot change who created the household', async () => {
    await assertFails(updateDoc(doc(db('ana'), 'households', HOUSE), { createdBy: 'eve' }));
  });
});

describe('members', () => {
  beforeEach(seed);

  test('a member renames only themselves', async () => {
    await assertSucceeds(updateDoc(doc(db('ana'), `households/${HOUSE}/members/ana`), { displayName: 'Ana M.' }));
  });

  test('display names are validated', async () => {
    await assertFails(updateDoc(doc(db('ana'), `households/${HOUSE}/members/ana`), { displayName: '' }));
    await assertFails(
      updateDoc(doc(db('ana'), `households/${HOUSE}/members/ana`), { displayName: 'x'.repeat(31) }),
    );
  });

  test('a member can leave, but cannot remove others', async () => {
    await env.withSecurityRulesDisabled((ctx) =>
      setDoc(doc(ctx.firestore(), `households/${HOUSE}/members/luis`), {
        displayName: 'Luis',
        joinCode: CODE,
        joinedAt: Timestamp.now(),
      }),
    );
    await assertFails(deleteDoc(doc(db('luis'), `households/${HOUSE}/members/ana`)));
    await assertSucceeds(deleteDoc(doc(db('luis'), `households/${HOUSE}/members/luis`)));
  });
});

describe('cars', () => {
  beforeEach(seed);

  const carDoc = (fs, id = 'car2') => doc(fs, `households/${HOUSE}/cars/${id}`);
  const validCar = () => ({
    name: 'Pickup',
    intervalDays: 3,
    lastStartedAt: null,
    lastStartedBy: null,
    lastStartId: null,
    createdAt: serverTimestamp(),
  });

  test('members add valid cars', async () => {
    await assertSucceeds(setDoc(carDoc(db('ana')), validCar()));
  });

  test('car fields are validated', async () => {
    const fs = db('ana');
    await assertFails(setDoc(carDoc(fs), { ...validCar(), intervalDays: 0 }));
    await assertFails(setDoc(carDoc(fs), { ...validCar(), intervalDays: 61 }));
    await assertFails(setDoc(carDoc(fs), { ...validCar(), intervalDays: 2.5 }));
    await assertFails(setDoc(carDoc(fs), { ...validCar(), name: '' }));
    await assertFails(setDoc(carDoc(fs), { ...validCar(), name: 'x'.repeat(41) }));
    await assertFails(setDoc(carDoc(fs), { ...validCar(), extra: true }));
  });

  test('type and color are optional and validated', async () => {
    const fs = db('ana');
    await assertSucceeds(setDoc(carDoc(fs, 'car3'), { ...validCar(), type: 'pickup', color: 'red' }));
    await assertFails(setDoc(carDoc(fs, 'car4'), { ...validCar(), type: 'tank' }));
    await assertFails(setDoc(carDoc(fs, 'car4'), { ...validCar(), color: '#ff0000' }));
    await assertSucceeds(updateDoc(doc(fs, `households/${HOUSE}/cars/car1`), { type: 'van', color: 'navy' }));
    await assertFails(updateDoc(doc(fs, `households/${HOUSE}/cars/car1`), { color: 'pink' }));
  });

  test('createdAt is immutable', async () => {
    await assertFails(
      updateDoc(doc(db('ana'), `households/${HOUSE}/cars/car1`), { createdAt: Timestamp.fromMillis(0) }),
    );
  });

  test('members update and delete cars', async () => {
    const fs = db('ana');
    await assertSucceeds(updateDoc(doc(fs, `households/${HOUSE}/cars/car1`), { intervalDays: 5 }));
    await assertSucceeds(deleteDoc(doc(fs, `households/${HOUSE}/cars/car1`)));
  });
});

describe('photos', () => {
  beforeEach(seed);

  const photoDoc = (fs, id) => doc(fs, `households/${HOUSE}/photos/${id}`);
  const photo = (uid, size = 2000) => ({
    data: Bytes.fromUint8Array(new Uint8Array(size).fill(7)),
    updatedAt: serverTimestamp(),
    updatedBy: uid,
  });

  test('members set the household photo and their own', async () => {
    const fs = db('ana');
    await assertSucceeds(setDoc(photoDoc(fs, 'household'), photo('ana')));
    await assertSucceeds(setDoc(photoDoc(fs, 'member_ana'), photo('ana')));
    await assertSucceeds(getDoc(photoDoc(fs, 'household')));
    await assertSucceeds(deleteDoc(photoDoc(fs, 'member_ana')));
  });

  test("nobody changes another member's photo", async () => {
    const fs = db('ana');
    await assertFails(setDoc(photoDoc(fs, 'member_luis'), photo('ana')));
    await assertFails(deleteDoc(photoDoc(fs, 'member_luis')));
    await assertFails(setDoc(photoDoc(fs, 'other'), photo('ana')));
  });

  test('photos are small bytes stamped by their author', async () => {
    const fs = db('ana');
    await assertFails(setDoc(photoDoc(fs, 'household'), photo('ana', 102401)));
    await assertFails(setDoc(photoDoc(fs, 'household'), { ...photo('ana'), data: 'base64...' }));
    await assertFails(setDoc(photoDoc(fs, 'household'), photo('luis')));
    await assertFails(setDoc(photoDoc(fs, 'household'), { ...photo('ana'), extra: 1 }));
  });

  test('leaving deletes your member document and photo together', async () => {
    const fs = db('ana');
    await assertSucceeds(setDoc(photoDoc(fs, 'member_ana'), photo('ana')));
    const batch = writeBatch(fs);
    batch.delete(doc(fs, `households/${HOUSE}/members/ana`));
    batch.delete(photoDoc(fs, 'member_ana'));
    await assertSucceeds(batch.commit());
  });

  test('outsiders neither read nor write photos', async () => {
    await assertFails(getDoc(photoDoc(db('eve'), 'household')));
    await assertFails(setDoc(photoDoc(db('eve'), 'household'), photo('eve')));
  });
});

describe('starts', () => {
  beforeEach(seed);

  const startDoc = (fs, id = 's1') => doc(fs, `households/${HOUSE}/cars/car1/starts/${id}`);
  const validStart = (uid = 'ana', startedAt = Timestamp.now()) => ({
    startedAt,
    startedBy: 'Ana',
    uid,
    recordedAt: serverTimestamp(),
  });

  test('a member records a start together with the car update', async () => {
    const fs = db('ana');
    const now = Timestamp.now();
    const batch = writeBatch(fs);
    batch.set(startDoc(fs), validStart('ana', now));
    batch.update(doc(fs, `households/${HOUSE}/cars/car1`), {
      lastStartedAt: now,
      lastStartedBy: 'Ana',
      lastStartId: 's1',
    });
    await assertSucceeds(batch.commit());
  });

  test('back-dated starts are allowed', async () => {
    const yesterday = Timestamp.fromMillis(Date.now() - 24 * 3600 * 1000);
    await assertSucceeds(setDoc(startDoc(db('ana')), validStart('ana', yesterday)));
  });

  test('starts far in the future are rejected', async () => {
    const tomorrow = Timestamp.fromMillis(Date.now() + 24 * 3600 * 1000);
    await assertFails(setDoc(startDoc(db('ana')), validStart('ana', tomorrow)));
  });

  test('cannot record a start as another user', async () => {
    await assertFails(setDoc(startDoc(db('ana')), validStart('luis')));
  });

  test('starts are immutable but deletable by members', async () => {
    const fs = db('ana');
    await assertSucceeds(setDoc(startDoc(fs), validStart()));
    await assertFails(updateDoc(startDoc(fs), { startedBy: 'Otro' }));
    await assertSucceeds(deleteDoc(startDoc(fs)));
  });

  test('outsiders cannot read or write starts', async () => {
    const fs = db('eve');
    await assertFails(getDocs(collection(fs, `households/${HOUSE}/cars/car1/starts`)));
    await assertFails(setDoc(startDoc(fs), validStart('eve')));
  });
});

describe('services', () => {
  beforeEach(seed);

  const serviceDoc = (fs, id = 'v1') => doc(fs, `households/${HOUSE}/services/${id}`);
  const validService = (overrides = {}) => ({
    carId: 'car1',
    kind: 'oil',
    doneAt: Timestamp.now(),
    odometerKm: 45300,
    cost: 120.5,
    note: 'Taller Don Luis',
    by: 'Ana',
    uid: 'ana',
    recordedAt: serverTimestamp(),
    ...overrides,
  });

  test('a member logs a service, with or without the optional fields', async () => {
    const fs = db('ana');
    await assertSucceeds(setDoc(serviceDoc(fs), validService()));
    await assertSucceeds(
      setDoc(serviceDoc(fs, 'v2'), validService({ kind: 'fuel', odometerKm: null, cost: null, note: null })),
    );
    await assertSucceeds(getDocs(collection(fs, `households/${HOUSE}/services`)));
  });

  test('rejects unknown kinds, cars that do not exist and out-of-range values', async () => {
    const fs = db('ana');
    const tomorrow = Timestamp.fromMillis(Date.now() + 24 * 3600 * 1000);
    for (const bad of [
      { kind: 'nitro' },
      { carId: 'ghost' },
      { odometerKm: -1 },
      { odometerKm: 12.5 },
      { cost: -3 },
      { cost: '120' },
      { note: '' },
      { note: 'x'.repeat(201) },
      { doneAt: tomorrow },
      { uid: 'luis' },
      { extra: true },
    ]) {
      await assertFails(setDoc(serviceDoc(fs), validService(bad)));
    }
  });

  test('entries are immutable but deletable by members', async () => {
    const fs = db('ana');
    await assertSucceeds(setDoc(serviceDoc(fs), validService()));
    await assertFails(updateDoc(serviceDoc(fs), { cost: 1 }));
    await assertSucceeds(deleteDoc(serviceDoc(fs)));
  });

  test('outsiders cannot read or write services', async () => {
    const fs = db('eve');
    await assertFails(getDocs(collection(fs, `households/${HOUSE}/services`)));
    await assertFails(setDoc(serviceDoc(fs), validService({ uid: 'eve' })));
  });

  test('deleting a car takes its services in the same batch', async () => {
    const fs = db('ana');
    await assertSucceeds(setDoc(serviceDoc(fs), validService()));
    const batch = writeBatch(fs);
    batch.delete(serviceDoc(fs));
    batch.delete(doc(fs, `households/${HOUSE}/cars/car1`));
    await assertSucceeds(batch.commit());
  });
});

describe('service plans', () => {
  beforeEach(seed);

  const planDoc = (fs, id = 'car1_oil') => doc(fs, `households/${HOUSE}/servicePlans/${id}`);
  const validPlan = (overrides = {}) => ({
    carId: 'car1',
    kind: 'oil',
    everyMonths: 6,
    everyKm: 5000,
    updatedAt: serverTimestamp(),
    ...overrides,
  });

  test('a member sets, changes and removes a plan', async () => {
    const fs = db('ana');
    await assertSucceeds(setDoc(planDoc(fs), validPlan()));
    await assertSucceeds(setDoc(planDoc(fs), validPlan({ everyKm: null })));
    await assertSucceeds(getDocs(collection(fs, `households/${HOUSE}/servicePlans`)));
    await assertSucceeds(deleteDoc(planDoc(fs)));
  });

  test('rejects empty plans, wrong ids, unknown cars and out-of-range intervals', async () => {
    const fs = db('ana');
    for (const [id, bad] of [
      ['car1_oil', { everyMonths: null, everyKm: null }],
      ['car1_fuel', {}],
      ['ghost_oil', { carId: 'ghost' }],
      ['car1_nitro', { kind: 'nitro' }],
      ['car1_oil', { everyMonths: 0 }],
      ['car1_oil', { everyMonths: 61 }],
      ['car1_oil', { everyKm: 99 }],
      ['car1_oil', { everyKm: 100001 }],
      ['car1_oil', { everyMonths: 1.5 }],
      ['car1_oil', { extra: true }],
    ]) {
      await assertFails(setDoc(planDoc(fs, id), validPlan(bad)));
    }
  });

  test('outsiders cannot read or write plans', async () => {
    const fs = db('eve');
    await assertFails(getDocs(collection(fs, `households/${HOUSE}/servicePlans`)));
    await assertFails(setDoc(planDoc(fs), validPlan()));
  });
});
