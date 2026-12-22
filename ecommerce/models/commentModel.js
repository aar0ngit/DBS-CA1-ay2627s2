const { query } = require("../config/database");

exports.create = (memberId, reviewId, parentId, text) =>
  query("CALL public.create_comment($1, $2, $3, $4)", [memberId, reviewId, parentId, text]);

exports.getComments = async (reviewId) => {
  const result = await query("SELECT * FROM public.get_comments($1)", [reviewId]);
  return result.rows;
};

exports.remove = (memberId, commentId) =>
  query("CALL public.delete_comment($1, $2)", [memberId, commentId]);
