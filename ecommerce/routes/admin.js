const router = require("express").Router();
const { verifyToken, verifyAdmin } = require("../middleware/auth");
const admin = require("../controllers/adminController");

router.get("/summary", verifyToken, verifyAdmin, admin.summary);
module.exports = router;
