const router = require("express").Router();
const comments = require("../controllers/commentController");
const { verifyToken } = require("../middleware/auth");

router.use(verifyToken);
router.post("/create", comments.create);
router.get("/retrieve/:reviewId", comments.retrieve);
router.delete("/delete", comments.remove);
module.exports = router;
