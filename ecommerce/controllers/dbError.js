module.exports = function handleDbError(err, res) {
  if (err.code === "P0001") {
    return res.status(400).json({ success: false, message: err.message });
  }
  const messages = {
    "23505": "This record already exists.",
    "23503": "The related record is unavailable.",
    "23514": "A value is outside the allowed range.",
  };
  const message = messages[err.code] ||
    (err.code?.startsWith("22") && "Check your dates, IDs and numeric values.");
  if (!message) console.error(err);
  res.status(message ? 400 : 500).json({ success: false, message: message || "Server error." });
};
