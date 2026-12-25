const { query } = require("../config/database");

exports.summary = async (filters, groupBy, sortBy, minTotal) => {
  const result = await query(
    "SELECT * FROM public.get_sale_order_summary($1,$2,$3,$4,$5,$6,$7,$8,$9)",
    [...filters, groupBy, sortBy, minTotal]
  );
  return result.rows;
};
