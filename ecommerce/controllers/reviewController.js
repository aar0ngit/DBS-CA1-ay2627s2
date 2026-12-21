const reviewModel = require("../models/reviewModel");

const handleDbError = require("./dbError");

const emptyToNull = (value) => value === "" ? null : value ?? null;

const createReview = async (req, res) => {
  try {
    const memberId = req.user.id;
    const productId = emptyToNull(req.body.productId);
    const rating = emptyToNull(req.body.rating);
    const reviewText = typeof req.body.reviewText === "string" ? req.body.reviewText : null;

    await reviewModel.createReview(memberId, productId, rating, reviewText);
    res.status(201).json({ success: true, message: "Review created successfully." });
  } catch (err) {
    handleDbError(err, res);
  }
};

const getReviews = async (req, res) => {
  try {
    const memberId = req.user.id;
    const reviews = await reviewModel.getReviewsByMember(memberId);
    res.json({ success: true, reviews });
  } catch (err) {
    handleDbError(err, res);
  }
};

const updateReview = async (req, res) => {
  try {
    const memberId = req.user.id;
    const reviewId = emptyToNull(req.body.reviewId);
    const rating = emptyToNull(req.body.rating);
    const reviewText = typeof req.body.reviewText === "string" ? req.body.reviewText : null;

    await reviewModel.updateReview(memberId, reviewId, rating, reviewText);
    res.json({ success: true, message: "Review updated successfully." });
  } catch (err) {
    handleDbError(err, res);
  }
};

const deleteReview = async (req, res) => {
  try {
    const memberId = req.user.id;
    const reviewId = emptyToNull(req.body.reviewId);

    await reviewModel.deleteReview(memberId, reviewId);
    res.json({ success: true, message: "Review deleted successfully." });
  } catch (err) {
    handleDbError(err, res);
  }
};

module.exports = {
  createReview,
  getReviews,
  updateReview,
  deleteReview,
};

module.exports.getProductReviews = async (req, res) => {
  try {
    const reviews = await reviewModel.getProductReviews(req.params.productId);
    res.json({ success: true, reviews });
  } catch (err) {
    handleDbError(err, res);
  }
};
