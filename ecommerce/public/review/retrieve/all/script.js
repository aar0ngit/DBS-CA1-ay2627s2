let myReviews = [];

document.addEventListener("DOMContentLoaded", () => {
  const token = localStorage.getItem("token");
  if (!token) {
    window.location.href = "/auth/login";
    return;
  }

  const username = localStorage.getItem("username") || "User";
  document.getElementById("navUsername").textContent = username;

  loadReviews();
});

async function loadReviews() {
  const token = localStorage.getItem("token");
  const listEl = document.getElementById("reviewList");
  const msgEl = document.getElementById("message");

  try {
    const res = await fetch("/api/review/retrieve/all", {
      headers: { Authorization: `Bearer ${token}` },
    });
    if (res.status === 401 || res.status === 403) {
      logout();
      return;
    }
    const data = await res.json();

    if (!data.success) {
      showMessage(msgEl, data.message || "Failed to load reviews.", "error");
      listEl.innerHTML = "";
      return;
    }

    myReviews = data.reviews || [];
    renderReviews(myReviews);
  } catch (err) {
    console.error(err);
    showMessage(msgEl, "Failed to load reviews. Please try again.", "error");
    listEl.innerHTML = "";
  }
}

function renderReviews(reviews) {
  const listEl = document.getElementById("reviewList");

  if (!reviews || reviews.length === 0) {
    listEl.innerHTML = `
      <div class="empty-state">
        <p>You have not written any reviews yet.</p>
        <a href="/review/create" class="btn btn-primary">Write a Review</a>
      </div>`;
    return;
  }

  listEl.innerHTML = reviews
    .map((r) => {
      const stars = "&#9733;".repeat(r.rating) + "&#9734;".repeat(5 - r.rating);
      const updated = r.updatedAt ? new Date(r.updatedAt).toLocaleString() : "-";
      return `
        <div class="review-card">
          <div class="review-card-header">
            <span class="review-id">Review ID: ${r.id}</span>
            <span class="review-date">Last Updated: ${escapeHtml(updated)}</span>
          </div>
          <div class="review-field"><strong>Product Name:</strong> ${escapeHtml(r.productName)}</div>
          <div class="review-field"><strong>Rating:</strong> <span class="review-stars">${stars}</span></div>
          <div class="review-field"><strong>Review Text:</strong> ${escapeHtml(r.reviewText)}</div>
          <div class="review-actions">
            <button class="btn btn-primary btn-sm" onclick="goToUpdate(${r.id})">Update</button>
            <button class="btn btn-danger btn-sm" onclick="goToDelete(${r.id})">Delete</button>
          </div>
        </div>`;
    })
    .join("");
}

function goToUpdate(reviewId) {
  const review = myReviews.find((r) => r.id === reviewId);
  localStorage.setItem("selectedReviewId", reviewId);
  if (review) {
    localStorage.setItem("selectedReviewRating", review.rating);
    localStorage.setItem("selectedReviewText", review.reviewText);
  }
  window.location.href = "/review/update";
}

function goToDelete(reviewId) {
  localStorage.setItem("selectedReviewId", reviewId);
  window.location.href = "/review/delete";
}

function escapeHtml(str) {
  return String(str ?? "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");
}

function showMessage(el, msg, type) {
  el.textContent = msg;
  el.className = `message ${type}`;
}

function logout() {
  localStorage.clear();
  window.location.href = "/auth/login";
}
