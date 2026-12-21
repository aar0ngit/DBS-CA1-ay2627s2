const { query } = require("../config/database");

const getAllProducts = async () => {
  const result = await query("SELECT * FROM public.product ORDER BY id");
  return result.rows;
};

const getProductById = async (id) => {
  const result = await query("SELECT * FROM public.product WHERE id = $1", [id]);
  return result.rows[0];
};

const getProductWithReviews = async (id) => {
  const product = await getProductById(id);
  const reviews = product ? await require("./reviewModel").getProductReviews(id) : [];
  return { product, reviews };
};

module.exports = { getAllProducts, getProductById, getProductWithReviews };
