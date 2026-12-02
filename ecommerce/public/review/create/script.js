let productMap = {};

document.addEventListener("DOMContentLoaded", () => {
  const token = localStorage.getItem("token");
  if (!token) {
    window.location.href = "/auth/login";
    return;
  }

  const username = localStorage.getItem("username") || "User";
  document.getElementById("navUsername").textContent = username;

  const selectedProductId = localStorage.getItem("selectedProductId");
  const selectedProductName = localStorage.getItem("selectedProductName");
  if (selectedProductId) {
    document.getElementById("productId").value = selectedProductId;
  }
  if (selectedProductName) {
    document.getElementById("pageTitle").textContent = `Create Review for ${selectedProductName}`;
  }

  loadProductSuggestions();

  document.getElementById("productId").addEventListener("input", (e) => {
    const name = productMap[e.target.value];
    document.getElementById("pageTitle").textContent = name
      ? `Create Review for ${name}`
      : "Create Review";
  });

  document.getElementById("createReviewForm").addEventListener("submit", handleCreateReview);
});

async function loadProductSuggestions() {
  const token = localStorage.getItem("token");
  try {
    const res = await fetch("/api/product/retrieve/all", {
      headers: { Authorization: `Bearer ${token}` },
    });
    if (res.status === 401 || res.status === 403) {
      logout();
      return;
    }
    const data = await res.json();
    if (data.success && Array.isArray(data.products)) {
      productMap = {};
      data.products.forEach((p) => {
        productMap[String(p.id)] = p.name;
      });
      const list = document.getElementById("productList");
      list.innerHTML = data.products
        .map((p) => `<option value="${p.id}">${p.name}</option>`)
        .join("");
    }
  } catch (err) {
    console.error("Failed to load product list:", err);
  }
}

async function handleCreateReview(e) {
  e.preventDefault();
  const token = localStorage.getItem("token");
  const msgEl = document.getElementById("message");

  const productId = document.getElementById("productId").value;
  const rating = document.getElementById("rating").value;
  const reviewText = document.getElementById("reviewText").value;

  try {
    const res = await fetch("/api/review/create", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${token}`,
      },
      body: JSON.stringify({ productId, rating, reviewText }),
    });

    if (res.status === 401 || res.status === 403) {
      logout();
      return;
    }

    const data = await res.json();
    if (data.success) {
      showMessage(msgEl, data.message || "Review created successfully.", "success");
      document.getElementById("createReviewForm").reset();
      document.getElementById("pageTitle").textContent = "Create Review";
      localStorage.removeItem("selectedProductId");
      localStorage.removeItem("selectedProductName");
    } else {
      showMessage(msgEl, data.message || "Failed to create review.", "error");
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
