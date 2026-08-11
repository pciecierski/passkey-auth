import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Smaller Railway/runtime footprint: traced server bundle instead of full node_modules.
  output: "standalone",
  eslint: {
    ignoreDuringBuilds: true,
  },
  typescript: {
    ignoreBuildErrors: false,
  },
  headers: async () => [
    {
      source: "/(.*)",
      headers: [
        {
          key: "Permissions-Policy",
          value: "publickey-credentials-create=*, publickey-credentials-get=*",
        },
      ],
    },
  ],
};

export default nextConfig;
