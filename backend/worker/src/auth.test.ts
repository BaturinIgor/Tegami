import { test } from "node:test";
import assert from "node:assert/strict";
import { createLocalJWKSet, exportJWK, generateKeyPair, SignJWT } from "jose";
import { verifyAppCheck, verifyIdToken, type FirebaseProject } from "./auth.js";

const project: FirebaseProject = { projectId: "tegami-1a8ba", projectNumber: "111", appIds: ["1:111:ios:abc"] };

async function keys() {
  const { publicKey, privateKey } = await generateKeyPair("RS256");
  const jwk = { ...(await exportJWK(publicKey)), kid: "k1", alg: "RS256" };
  return { privateKey, jwks: createLocalJWKSet({ keys: [jwk] }) };
}

function token(privateKey: CryptoKey, claims: Record<string, unknown>, iss: string, aud: string | string[], sub: string) {
  return new SignJWT(claims).setProtectedHeader({ alg: "RS256", kid: "k1" })
    .setIssuer(iss).setAudience(aud).setSubject(sub).setIssuedAt().setExpirationTime("1h").sign(privateKey);
}

test("App Check token from our app passes, another app or project fails", async () => {
  const { privateKey, jwks } = await keys();
  const iss = "https://firebaseappcheck.googleapis.com/111";
  const good = await token(privateKey, {}, iss, ["projects/111", "projects/tegami-1a8ba"], "1:111:ios:abc");
  await verifyAppCheck(good, project, jwks);
  const otherApp = await token(privateKey, {}, iss, ["projects/111"], "1:111:ios:zzz");
  await assert.rejects(verifyAppCheck(otherApp, project, jwks));
  const otherProject = await token(privateKey, {}, "https://firebaseappcheck.googleapis.com/999", ["projects/999"], "1:111:ios:abc");
  await assert.rejects(verifyAppCheck(otherProject, project, jwks));
});

test("ID token gives the uid; wrong audience or a foreign key fails", async () => {
  const { privateKey, jwks } = await keys();
  const iss = "https://securetoken.google.com/tegami-1a8ba";
  assert.equal(await verifyIdToken(await token(privateKey, {}, iss, "tegami-1a8ba", "uid-1"), project, jwks), "uid-1");
  await assert.rejects(verifyIdToken(await token(privateKey, {}, iss, "other", "uid-1"), project, jwks));
  const stranger = await keys();
  await assert.rejects(verifyIdToken(await token(stranger.privateKey, {}, iss, "tegami-1a8ba", "uid-1"), project, jwks));
});
