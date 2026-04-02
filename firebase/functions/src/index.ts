import {initializeApp} from "firebase-admin/app";
import {getAuth, type UpdateRequest} from "firebase-admin/auth";
import * as functions from "firebase-functions/v1";
import {createMyiamApi, MyiamApiError} from "@myiam.io/web-sdk/server";
import type {MyiamApi, UserProfiles} from "@myiam.io/web-sdk/server";

initializeApp();

// ── MyIAM API ──

let _api: MyiamApi | null = null;
function api(): MyiamApi {
  return _api ??= createMyiamApi({
    serviceUid: process.env.MYIAM_SERVICE_UID!,
    apiKey: process.env.MYIAM_API_KEY!,
  });
}

const auth = () => getAuth();

// ── Profile Sync ──

function buildFirebaseProfile(
  username: string | undefined,
  profile: UserProfiles | undefined,
) {
  const update: UpdateRequest = {};
  const claims: Record<string, string> = {};

  if (profile?.name) update.displayName = profile.name;
  else if (username) update.displayName = username;
  if (profile?.email) update.email = profile.email;
  if (profile?.mobile_number) update.phoneNumber = profile.mobile_number;
  else if (profile?.phone_number) update.phoneNumber = profile.phone_number;

  if (profile?.nickname) claims.nickname = profile.nickname;
  if (profile?.gender) claims.gender = profile.gender;
  if (profile?.birth_year) claims.birthYear = profile.birth_year;
  if (profile?.birthday) claims.birthday = profile.birthday;
  if (profile?.date_of_birth) claims.dateOfBirth = profile.date_of_birth;
  if (profile?.home_number) claims.homeNumber = profile.home_number;
  if (profile?.address) claims.address = JSON.stringify(profile.address);

  return {update, claims};
}

async function upsertFirebaseUser(uid: string, update: UpdateRequest) {
  try {
    await auth().updateUser(uid, update);
  } catch (e: unknown) {
    if ((e as {code?: string}).code === "auth/user-not-found") {
      await auth().createUser({
        uid,
        email: update.email,
        displayName: update.displayName,
        phoneNumber: update.phoneNumber,
      });
    }
  }
}

// ── Cloud Function ──

/**
 * MyIAM access_token → Firebase Custom Token 교환.
 *
 * 1. 토큰 검증 (getTokenInfo)
 * 2. 사용자 정보 + 프로필 병렬 조회
 * 3. Firebase Auth 프로필 동기화
 * 4. Custom Token 발급
 */
export const mintFirebaseToken = functions.https.onCall(async (data) => {
  const {accessToken} = data;
  if (!accessToken || typeof accessToken !== "string") {
    throw new functions.https.HttpsError("invalid-argument", "accessToken is required");
  }

  // 1. 토큰 검증
  const tokenInfo = await api().getTokenInfo(accessToken).catch((e) => {
    if (e instanceof MyiamApiError) {
      throw new functions.https.HttpsError("unauthenticated", `MyIAM token verification failed: ${e.message}`);
    }
    throw new functions.https.HttpsError("unauthenticated", "Invalid or expired MyIAM token");
  });

  if (!tokenInfo.active || !tokenInfo.service_user_uid) {
    throw new functions.https.HttpsError("unauthenticated", "MyIAM token is not active");
  }

  const uid = tokenInfo.service_user_uid;

  // 2. 사용자 정보 + 프로필 병렬 조회
  const [userResult, profileResult] = await Promise.allSettled([
    api().getUser({accessToken}),
    api().getServiceUserProfile({accessToken, serviceUserUid: uid}),
  ]);

  // 3. Firebase Auth 프로필 동기화
  const username = userResult.status === "fulfilled" ? userResult.value.username : undefined;
  const profile = profileResult.status === "fulfilled" ? profileResult.value.data : undefined;
  const {update, claims} = buildFirebaseProfile(username, profile);

  await Promise.all([
    Object.keys(update).length > 0 ? upsertFirebaseUser(uid, update) : undefined,
    Object.keys(claims).length > 0 ? auth().setCustomUserClaims(uid, claims) : undefined,
  ]);

  // 4. Custom Token 발급
  return {firebaseToken: await auth().createCustomToken(uid)};
});
