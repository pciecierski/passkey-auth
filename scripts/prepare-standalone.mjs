import { cpSync, existsSync, mkdirSync } from "fs";
import { dirname, join } from "path";

const root = process.cwd();
const standalone = join(root, ".next/standalone");

if (!existsSync(standalone)) {
  console.log("prepare-standalone: no .next/standalone output, skipping");
  process.exit(0);
}

function copyIntoStandalone(source, destination) {
  if (!existsSync(source)) {
    return;
  }
  mkdirSync(dirname(destination), { recursive: true });
  cpSync(source, destination, { recursive: true });
}

mkdirSync(join(standalone, "scripts"), { recursive: true });

copyIntoStandalone(join(root, "public"), join(standalone, "public"));
copyIntoStandalone(join(root, ".next/static"), join(standalone, ".next/static"));
copyIntoStandalone(join(root, "prisma"), join(standalone, "prisma"));
copyIntoStandalone(
  join(root, "scripts/ensure-database-url.mjs"),
  join(standalone, "scripts/ensure-database-url.mjs"),
);
copyIntoStandalone(
  join(root, "scripts/start-production.sh"),
  join(standalone, "scripts/start-production.sh"),
);

console.log("prepare-standalone: copied public, static, prisma, and start scripts");
