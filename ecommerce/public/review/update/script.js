document.addEventListener("DOMContentLoaded", () => {
  const token = localStorage.getItem("token");
  if (!token) {
    window.location.href = "/auth/login";
    return;
  }

  const username = localStorage.getItem("username") || "User";
  document.getElementById("navUsername").textContent = username;

  const selectedReviewId = localStorage.getItem("selectedReviewId");
  const selectedRating = localStorage.getItem("selectedReviewRating");
  const selectedText = localStorage.getItem("selectedReviewText");

  if (selectedReviewId) document.getElementById("reviewId").value = selectedReviewId;
  if (selectedRating) document.getElementById("rating").value = selectedRating;
  if (selectedText) document.getElementById("reviewText").value = selectedText;

  document.getElementById("updateReviewForm").addEventListener("submit", handleUpdateReview);
});

async function handleUpdateReview(e) {
  e.preventDefault();
  const token = localStorage.getItem("token");
  const msgEl = document.getElementById("message");

  const reviewId = document.getElementById("reviewId").value;
  const rating = document.getElementById("rating").value;
  const reviewText = document.getElementById("reviewText").value;

  try {
    const res = await fetch("/api/review/update", {
      method: "PUT",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${token}`,
      },
      body: JSON.stringify({ reviewId, rating, reviewText }),
    });

    if (res.status === 401 || res.status === 403) {
      logout();
      return;
    }

    const data = await res.json();
    if (data.success) {
      showMessage(msgEl, data.message || "Review updated successfully.", "success");
      localStorage.removeItem("selectedReviewId");
      localStorage.removeItem("selectedReviewRating");
      localStorage.removeItem("selectedReviewText");
    } else {
      showMessage(msgEl, data.message || "Failed to update review.", "error");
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
