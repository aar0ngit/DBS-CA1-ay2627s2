const { query } = require("../config/database");

const createReview = async (memberId, productId, rating, reviewText) => {
  await query("CALL public.create_review($1, $2, $3, $4)", [
    memberId,
    productId,
    rating,
    reviewText,
  ]);
};

const getReviewsByMember = async (memberId) => {
  const result = await query("SELECT * FROM public.get_reviews($1)", [memberId]);
  return result.rows;
};

const updateReview = async (memberId, reviewId, rating, reviewText) => {
  await query("CALL public.update_review($1, $2, $3, $4)", [
    memberId,
    reviewId,
    rating,
    reviewText,
  ]);
};

const deleteReview = async (memberId, reviewId) => {
  await query("CALL public.delete_review($1, $2)", [memberId, reviewId]);
};

module.exports = {
  createReview,
  getReviewsByMember,
  updateReview,
  deleteReview,
};

module.exports.getProductReviews = async (productId) => {
  const result = await query("SELECT * FROM public.get_product_reviews($1)", [productId]);
  return result.rows;
};
