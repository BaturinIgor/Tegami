// Who may call the server: the real app (Firebase App Check, App Attest) and an anonymous Firebase user (the uid
// counts free letters). Both are Google-signed JWTs, checked here against Google's public keys: no Google Cloud needed.
import { createRemoteJWKSet, jwtVerify, type JWTVerifyGetKey } from "jose";

export interface FirebaseProject {
  projectId: string; // "tegami-1a8ba"
  projectNumber: string; // "123456789012"
  appIds: string[]; // Firebase app IDs allowed to call, e.g. "1:123456789012:ios:abc…"; empty = any app of the project
}

const appCheckKeys = createRemoteJWKSet(new URL("https://firebaseappcheck.googleapis.com/v1/jwks"));
const idTokenKeys = createRemoteJWKSet(
  new URL("https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com"),
);

/** Throws unless the App Check token was issued for one of our apps. */
export async function verifyAppCheck(token: string, project: FirebaseProject, keys: JWTVerifyGetKey = appCheckKeys): Promise<void> {
  const { payload } = await jwtVerify(token, keys, {
    issuer: `https://firebaseappcheck.googleapis.com/${project.projectNumber}`,
    audience: `projects/${project.projectNumber}`,
    algorithms: ["RS256"],
  });
  if (project.appIds.length > 0 && !project.appIds.includes(String(payload.sub))) throw new Error("app_id");
}

/** The anonymous user's uid, if the Firebase ID token is valid. */
export async function verifyIdToken(token: string, project: FirebaseProject, keys: JWTVerifyGetKey = idTokenKeys): Promise<string> {
  const { payload } = await jwtVerify(token, keys, {
    issuer: `https://securetoken.google.com/${project.projectId}`,
    audience: project.projectId,
    algorithms: ["RS256"],
  });
  if (typeof payload.sub !== "string" || payload.sub.length === 0 || payload.sub.length > 128) throw new Error("sub");
  return payload.sub;
}
