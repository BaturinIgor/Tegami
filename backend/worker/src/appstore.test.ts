import { test } from "node:test";
import assert from "node:assert/strict";
import "reflect-metadata";
import * as x509 from "@peculiar/x509";
import { CompactSign } from "jose";
import { APPLE_ROOT_CA_G3, isActivePro } from "./appstore.js";

x509.cryptoProvider.set(globalThis.crypto);
const alg = { name: "ECDSA", namedCurve: "P-256", hash: "SHA-256" };
const NOW = Date.UTC(2026, 11, 4);

/** A chain shaped like Apple's (root -> intermediate -> leaf, with the marker extensions), signed by our own test root. */
async function chain(markers = true) {
  const rootKeys = await crypto.subtle.generateKey(alg, true, ["sign", "verify"]);
  const interKeys = await crypto.subtle.generateKey(alg, true, ["sign", "verify"]);
  const leafKeys = await crypto.subtle.generateKey(alg, true, ["sign", "verify"]);
  const validity = { notBefore: new Date(NOW - 86_400_000), notAfter: new Date(NOW + 365 * 86_400_000) };
  const root = await x509.X509CertificateGenerator.createSelfSigned({
    serialNumber: "01", name: "CN=Test Root", keys: rootKeys, signingAlgorithm: alg, ...validity,
    extensions: [new x509.BasicConstraintsExtension(true, undefined, true)],
  });
  const inter = await x509.X509CertificateGenerator.create({
    serialNumber: "02", subject: "CN=Test Intermediate", issuer: root.subject, publicKey: interKeys.publicKey,
    signingKey: rootKeys.privateKey, signingAlgorithm: alg, ...validity,
    extensions: [new x509.BasicConstraintsExtension(true, 0, true),
      ...(markers ? [new x509.Extension("1.2.840.113635.100.6.2.1", false, new Uint8Array([5, 0]))] : [])],
  });
  const leaf = await x509.X509CertificateGenerator.create({
    serialNumber: "03", subject: "CN=Test Leaf", issuer: inter.subject, publicKey: leafKeys.publicKey,
    signingKey: interKeys.privateKey, signingAlgorithm: alg, ...validity,
    extensions: markers ? [new x509.Extension("1.2.840.113635.100.6.11.1", false, new Uint8Array([5, 0]))] : [],
  });
  const b64 = (c: x509.X509Certificate) => Buffer.from(c.rawData).toString("base64");
  return { x5c: [b64(leaf), b64(inter), b64(root)], key: leafKeys.privateKey };
}

async function jws(c: { x5c: string[]; key: CryptoKey }, tx: Record<string, unknown>) {
  return new CompactSign(new TextEncoder().encode(JSON.stringify(tx)))
    .setProtectedHeader({ alg: "ES256", x5c: c.x5c }).sign(c.key);
}

const active = { bundleId: "com.tegami.tegami", productId: "com.tegami.pro.yearly", expiresDate: NOW + 86_400_000, environment: "Production" };

test("a transaction signed through the trusted chain is Pro while active", async () => {
  const c = await chain();
  const root = c.x5c[2];
  assert.equal(await isActivePro(await jws(c, active), NOW, root), true);
  assert.equal(await isActivePro(await jws(c, { ...active, expiresDate: NOW - 1 }), NOW, root), false);
  assert.equal(await isActivePro(await jws(c, { ...active, revocationDate: NOW - 1 }), NOW, root), false);
  assert.equal(await isActivePro(await jws(c, { ...active, bundleId: "com.other.app" }), NOW, root), false);
  assert.equal(await isActivePro(await jws(c, { ...active, productId: "com.other.pro" }), NOW, root), false);
});

test("anything not ending in Apple's root, or without Apple's markers, is not Pro", async () => {
  const c = await chain();
  assert.equal(await isActivePro(await jws(c, active), NOW), false); // our test root is not Apple Root CA - G3
  const noMarkers = await chain(false);
  assert.equal(await isActivePro(await jws(noMarkers, active), NOW, noMarkers.x5c[2]), false);
  assert.equal(await isActivePro("not.a.jws", NOW), false);
  assert.equal(await isActivePro(undefined, NOW), false);
  assert.ok(APPLE_ROOT_CA_G3.startsWith("MIICQzCCAcmgAwIBAgIILcX8iNLFS5Uw"));
});

test("a payload swapped under a valid signature is rejected", async () => {
  const c = await chain();
  const [h, , s] = (await jws(c, { ...active, expiresDate: NOW - 1 })).split(".");
  const forged = Buffer.from(JSON.stringify(active)).toString("base64url");
  assert.equal(await isActivePro(`${h}.${forged}.${s}`, NOW, c.x5c[2]), false);
});
