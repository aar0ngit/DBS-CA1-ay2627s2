document.addEventListener("DOMContentLoaded", () => {
  const token = localStorage.getItem("token");
  if (!token) {
    window.location.href = "/auth/login";
    return;
  }

  const username = localStorage.getItem("username") || "User";
  document.getElementById("navUsername").textContent = username;

  const selectedReviewId = localStorage.getItem("selectedReviewId");
  if (selectedReviewId) {
    document.getElementById("reviewId").value = selectedReviewId;
  }

  document.getElementById("deleteReviewForm").addEventListener("submit", handleDeleteReview);
});

async function handleDeleteReview(e) {
  e.preventDefault();
  const token = localStorage.getItem("token");
  const msgEl = document.getElementById("message");
  const reviewId = document.getElementById("reviewId").value;

  if (reviewId && !window.confirm(`Delete review #${reviewId}? This also removes its comments.`)) {
    return;
  }

  try {
    const res = await fetch("/api/review/delete", {
      method: "DELETE",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${token}`,
      },
      body: JSON.stringify({ reviewId }),
    });

    if (res.status === 401 || res.status === 403) {
      logout();
      return;
    }

    const data = await res.json();
    if (data.success) {
      showMessage(msgEl, data.message || "Review deleted successfully.", "success");
      document.getElementById("deleteReviewForm").reset();
      localStorage.removeItem("selectedReviewId");
    } else {
      showMessage(msgEl, data.message || "Failed to delete review.", "error");
    }
  } catch (err) {
    console.error(err);
    showMessage(msgEl, "Cannot connect to server.", "error");
  }
}

function showMessage(el, msg, type) {
  el.textContent = msg;
  el.className = `message ${type}`;
}

function logout() {
  localStorage.clear();
  window.location.href = "/auth/login";
}
