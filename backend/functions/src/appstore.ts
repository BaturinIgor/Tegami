import { readFileSync, readdirSync, existsSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { Environment, SignedDataVerifier } from "@apple/app-store-server-library";

// Verifies the StoreKit 2 transaction the app sends (Transaction.jwsRepresentation), so Pro is decided here,
// not by the app. Apple root certificates are downloaded by `npm run certs` into certs/.

export const BUNDLE_ID = "com.tegami.tegami";
export const PRO_PRODUCT_IDS = ["com.tegami.pro.monthly", "com.tegami.pro.yearly"];

const certsDir = join(fileURLToPath(new URL(".", import.meta.url)), "..", "certs");

function rootCerts(): Buffer[] {
  if (!existsSync(certsDir)) return [];
  return readdirSync(certsDir)
    .filter((f) => f.endsWith(".cer"))
    .map((f) => readFileSync(join(certsDir, f)));
}

let verifiers: SignedDataVerifier[] | undefined;

function getVerifiers(appAppleId: number | undefined): SignedDataVerifier[] {
  if (verifiers) return verifiers;
  const certs = rootCerts();
  if (certs.length === 0) throw new Error("No Apple root certificates in functions/certs (run npm run certs)");
  verifiers = [new SignedDataVerifier(certs, true, Environment.SANDBOX, BUNDLE_ID)];
  if (appAppleId) verifiers.unshift(new SignedDataVerifier(certs, true, Environment.PRODUCTION, BUNDLE_ID, appAppleId));
  return verifiers;
}

/** True if the signed transaction is an active, unrevoked Tegami Pro subscription. */
export async function isActivePro(jws: string | undefined, appAppleId: number | undefined, now = Date.now()): Promise<boolean> {
  if (!jws || jws.length > 20_000) return false;
  for (const verifier of getVerifiers(appAppleId)) {
    try {
      const tx = await verifier.verifyAndDecodeTransaction(jws);
      if (!tx.productId || !PRO_PRODUCT_IDS.includes(tx.productId)) return false;
      if (tx.revocationDate) return false;
      return (tx.expiresDate ?? 0) > now;
    } catch {
      // Wrong environment or bad signature: try the next verifier.
    }
  }
  return false;
}
