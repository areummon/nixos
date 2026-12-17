import test from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { OptMem } from "./memory.ts";

const ctx = { ui: { setStatus() {}, notify() {} } };
const cfg = (memoryDir) => ({
  memoryDir, nodeBytes: 512, viewBytes: 16000, jobs: 8, tries: 5, retryMs: 10, capChars: 30000,
  replaceContext: true, disableModelCompactor: true, compactorMaxTokens: 1000,
});

async function settle(mem) {
  while (!mem.settled()) await new Promise(r => setImmediate(r));
}

test("a second session that can't take the lock never overwrites the first one's log", async () => {
  const dir = mkdtempSync(join(tmpdir(), "optmem-lock-"));
  const first = new OptMem(cfg(dir));
  try {
    await first.start(ctx);
    await first.log("user", "first session, message zero");
    await settle(first);

    const second = new OptMem(cfg(dir));
    await assert.rejects(second.start(ctx), /refusing to start/);
    assert.equal(await second.log("user", "second session"), undefined);
    await second.commit();

    first.shutdown();
    const reloaded = new OptMem(cfg(dir));
    reloaded.load();
    assert.deepEqual(reloaded.root.map(m => m.text), ["first session, message zero"]);
  } finally {
    first.shutdown();
    rmSync(dir, { recursive: true, force: true });
  }
});
