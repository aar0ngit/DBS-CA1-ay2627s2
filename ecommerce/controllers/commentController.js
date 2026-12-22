const comments = require("../models/commentModel");
const handleDbError = require("./dbError");

exports.create = async (req, res) => {
  try {
    const { reviewId, parentCommentId, commentText } = req.body;
    await comments.create(req.user.id, reviewId, parentCommentId ?? null,
      typeof commentText === "string" ? commentText : null);
    res.status(201).json({ success: true, message: "Comment posted." });
  } catch (err) {
    handleDbError(err, res);
  }
};

exports.retrieve = async (req, res) => {
  try {
    res.json({ success: true, comments: await comments.getComments(req.params.reviewId) });
  } catch (err) {
    handleDbError(err, res);
  }
};

exports.remove = async (req, res) => {
  try {
    await comments.remove(req.user.id, req.body.commentId);
    res.json({ success: true, message: "Comment deleted." });
  } catch (err) {
    handleDbError(err, res);
  }
};
