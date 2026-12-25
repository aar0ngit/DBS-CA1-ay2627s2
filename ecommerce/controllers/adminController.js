const admin = require("../models/adminModel");
const handleDbError = require("./dbError");

exports.summary = async (req, res) => {
  try {
    const q = req.query;
    const filters = [q.startDate, q.endDate, q.productCategory, q.genderFilter,
      q.statusFilter, q.ageGroup].map(value => value || null);
    const [rows, totals] = await Promise.all([
      admin.summary(filters, q.groupBy || "detail", q.sortBy || "latest", q.minTotal || null),
      admin.summary(filters, "totals", "latest", null),
    ]);
    res.json({ success: true, rows, totals: totals[0] || null });
  } catch (err) {
    handleDbError(err, res);
  }
};
