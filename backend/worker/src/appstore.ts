// Verifies the StoreKit 2 transaction the app sends (Transaction.jwsRepresentation), so Pro is decided here, not by
// the app. Same checks as Apple's app-store-server-library, with Web Crypto only (it runs on Cloudflare Workers):
// the x5c chain ends in Apple Root CA - G3, each certificate signs the next, the leaf and intermediate carry Apple's
// marker extensions, and the leaf signed the JWS.
import "reflect-metadata"; // needed by @peculiar/x509
import * as x509 from "@peculiar/x509";
import { compactVerify, decodeProtectedHeader, importX509 } from "jose";

x509.cryptoProvider.set(globalThis.crypto);

export const BUNDLE_ID = "com.tegami.tegami";
export const PRO_PRODUCT_IDS = ["com.tegami.pro.monthly", "com.tegami.pro.yearly"];

// Apple Root CA - G3 (https://www.apple.com/certificateauthority/AppleRootCA-G3.cer), DER as base64.
export const APPLE_ROOT_CA_G3 = "MIICQzCCAcmgAwIBAgIILcX8iNLFS5UwCgYIKoZIzj0EAwMwZzEbMBkGA1UEAwwSQXBwbGUgUm9vdCBDQSAtIEczMSYwJAYDVQQLDB1BcHBsZSBDZXJ0aWZpY2F0aW9uIEF1dGhvcml0eTETMBEGA1UECgwKQXBwbGUgSW5jLjELMAkGA1UEBhMCVVMwHhcNMTQwNDMwMTgxOTA2WhcNMzkwNDMwMTgxOTA2WjBnMRswGQYDVQQDDBJBcHBsZSBSb290IENBIC0gRzMxJjAkBgNVBAsMHUFwcGxlIENlcnRpZmljYXRpb24gQXV0aG9yaXR5MRMwEQYDVQQKDApBcHBsZSBJbmMuMQswCQYDVQQGEwJVUzB2MBAGByqGSM49AgEGBSuBBAAiA2IABJjpLz1AcqTtkyJygRMc3RCV8cWjTnHcFBbZDuWmBSp3ZHtfTjjTuxxEtX/1H7YyYl3J6YRbTzBPEVoA/VhYDKX1DyxNB0cTddqXl5dvMVztK517IDvYuVTZXpmkOlEKMaNCMEAwHQYDVR0OBBYEFLuw3qFYM4iapIqZ3r6966/ayySrMA8GA1UdEwEB/wQFMAMBAf8wDgYDVR0PAQH/BAQDAgEGMAoGCCqGSM49BAMDA2gAMGUCMQCD6cHEFl4aXTQY2e3v9GwOAEZLuN+yRhHFD/3meoyhpmvOwgPUnPWTxnS4at+qIxUCMG1mihDK1A3UT82NQz60imOlM27jbdoXt2QfyFMm+YhidDkLF1vLUagM6BgD56KyKA==";
const LEAF_MARKER = "1.2.840.113635.100.6.11.1";
const INTERMEDIATE_MARKER = "1.2.840.113635.100.6.2.1";

export interface Transaction {
  bundleId?: string;
  productId?: string;
  expiresDate?: number;
  revocationDate?: number;
  environment?: string;
}

/** The transaction if the JWS is signed through Apple's chain, else null. */
export async function verifyTransaction(jws: string, now: number, root = APPLE_ROOT_CA_G3): Promise<Transaction | null> {
  const header = decodeProtectedHeader(jws);
  const chain = header.x5c;
  if (header.alg !== "ES256" || !Array.isArray(chain) || chain.length !== 3) return null;
  if (chain[2] !== root) return null;
  const [leaf, intermediate, anchor] = chain.map((b64) => new x509.X509Certificate(b64));
  if (!leaf.getExtension(LEAF_MARKER) || !intermediate.getExtension(INTERMEDIATE_MARKER)) return null;
  const date = new Date(now);
  if (!(await intermediate.verify({ publicKey: anchor, date }))) return null;
  if (!(await leaf.verify({ publicKey: intermediate, date }))) return null;
  const key = await importX509(leaf.toString("pem"), "ES256");
  const { payload } = await compactVerify(jws, key);
  return JSON.parse(new TextDecoder().decode(payload)) as Transaction;
}

/** True if the signed transaction is an active, unrevoked Tegami Pro subscription. */
export async function isActivePro(jws: string | undefined, now = Date.now(), root = APPLE_ROOT_CA_G3): Promise<boolean> {
  if (!jws || jws.length > 20_000) return false;
  try {
    const tx = await verifyTransaction(jws, now, root);
    if (!tx || tx.bundleId !== BUNDLE_ID) return false;
    if (!tx.productId || !PRO_PRODUCT_IDS.includes(tx.productId)) return false;
    if (tx.revocationDate) return false;
    return (tx.expiresDate ?? 0) > now;
  } catch {
    return false;
  }
}
