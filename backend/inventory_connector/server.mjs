import { createServer } from "node:http";
import mysql from "mysql2/promise";
import { inventoryHandler } from "./handler.mjs";
const env = process.env;
if (
  !env.INVENTORY_CONNECTOR_KEY || env.INVENTORY_CONNECTOR_KEY.length < 32 ||
  !/^[a-f0-9-]{36}$/i.test(env.DEMO_PHARMACY_ID ?? "") || !env.MYSQL_PASSWORD
) throw Error("Missing connector configuration");
const pool = mysql.createPool({
  host: env.MYSQL_HOST ?? "mysql",
  user: "inventory_reader",
  password: env.MYSQL_PASSWORD,
  database: "inventory_demo",
  connectionLimit: 2,
  connectTimeout: 5000,
  timezone: "Z",
});
const server = createServer(inventoryHandler({
  key: env.INVENTORY_CONNECTOR_KEY,
  pharmacyId: env.DEMO_PHARMACY_ID,
  async readRows(pharmacyId) {
    const [rows] = await pool.query({
      sql:
        "SELECT product_code,display_name,CAST(quantity AS CHAR) AS quantity,unit,DATE_FORMAT(as_of,'%Y-%m-%dT%H:%i:%sZ') AS as_of FROM inventory WHERE pharmacy_id=? ORDER BY product_code LIMIT 501",
      values: [pharmacyId],
      timeout: 3000,
    });
    return rows;
  },
}));
server.requestTimeout = 8000;
server.headersTimeout = 5000;
server.listen(
  Number(env.PORT ?? 8799),
  "0.0.0.0",
  () => console.log("Synthetic inventory connector ready"),
);
process.on("SIGTERM", () => {
  server.close();
  void pool.end();
});
