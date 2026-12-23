let allProducts = [];

document.addEventListener("DOMContentLoaded", () => {
  const username = localStorage.getItem("username") || "User";
  document.getElementById("navUsername").textContent = username;

  const token = localStorage.getItem("token");
  if (!token) {
    window.location.href = "/auth/login";
    return;
  }
  loadProducts();
});

const memberId = Number(localStorage.getItem("memberId"));
const dialog = document.getElementById("productDetail");
const threadList = document.getElementById("threads");

function element(tag, text) {
  const node = document.createElement(tag);
  if (text != null) node.textContent = text;
  return node;
}

function button(label, action) {
  const btn = element("button", label);
  btn.type = "button";
  btn.onclick = action;
  return btn;
}

async function request(path, method = "GET", body) {
  const response = await fetch("/api/" + path, {
    method,
    headers: {
      Authorization: "Bearer " + localStorage.getItem("token"),
      "Content-Type": "application/json"
    },
    body: JSON.stringify(body)
  });
  if (response.status === 401 || response.status === 403) logout();
  const data = await response.json();
  if (!response.ok) throw new Error(data.message);
  return data;
}

async function loadProducts() {
  try {
    allProducts = (await request("product/retrieve/all")).products;
    filterProducts();
  } catch (err) {
    showError(err.message);
  }
}

function renderProducts(products) {
  const grid = document.getElementById("productGrid");
  grid.replaceChildren();
  document.getElementById("productCount").textContent = products.length + " products";
  if (!products.length) grid.append(element("p", "No matching products."));
  for (const p of products) {
    const card = document.getElementById("productCard").content.cloneNode(true);
    const set = (selector, text) => { card.querySelector(selector).textContent = text; };
    set(".product-name", p.name);
    set(".product-type-badge", p.productType);
    set(".product-price", "S$" + Number(p.unitPrice).toFixed(2));
    set(".product-stock", p.stockQuantity + " in stock");
    set(".product-description", p.description);
    set(".product-country", "Made in " + p.country);
    card.querySelector(".view").onclick = () => openProduct(p);
    card.querySelector(".write").onclick = () => goToReview(p.id, encodeURIComponent(p.name));
    grid.append(card);
  }
}

let selectedProduct;
async function openProduct(product) {
  selectedProduct = product;
  document.getElementById("detailTitle").textContent = product.name;
  document.getElementById("detailInfo").textContent =
    "S$" + Number(product.unitPrice).toFixed(2) + " | " + product.description;
  threadList.textContent = "Loading reviews...";
  dialog.showModal();
  try {
    const { reviews } = await request("review/product/" + product.id);
    if (selectedProduct !== product) return;
    threadList.textContent = reviews.length ? "" : "No reviews yet.";
    for (const review of reviews) {
      const section = element("article");
      const stars = "★".repeat(review.rating) + "☆".repeat(5 - review.rating);
      section.append(element("h3", review.username + "  " + stars),
        element("small", "Review #" + review.id + " · Updated " + new Date(review.updatedAt).toLocaleString()),
        element("p", review.reviewText));
      const thread = element("div");
      section.append(thread);
      threadList.append(section);
      loadThread(review, thread);
    }
  } catch (err) {
    if (selectedProduct === product) threadList.textContent = err.message;
  }
}

function commentForm(review, parentId, thread) {
  const form = element("form");
  const input = element("textarea");
  input.placeholder = parentId ? "Write a reply" : "Add a comment";
  input.setAttribute("aria-label", input.placeholder);
  const post = element("button", parentId ? "Post reply" : "Post comment");
  const error = element("span");
  error.setAttribute("role", "alert");
  form.append(input, post, error);
  form.onsubmit = async event => {
    event.preventDefault();
    post.disabled = true;
    try {
      await request("comment/create", "POST", {
        reviewId: review.id, parentCommentId: parentId, commentText: input.value
      });
      await loadThread(review, thread, "Comment posted.");
    } catch (err) {
      error.textContent = err.message;
      post.disabled = false;
    }
  };
  return form;
}

async function loadThread(review, thread, notice = "") {
  thread.textContent = "Loading comments...";
  try {
    const { comments } = await request("comment/retrieve/" + review.id);
    const status = element("small", notice || (comments.length ? "Comments" : "No comments yet."));
    status.setAttribute("role", "status");
    thread.replaceChildren(status);
    const isAuthor = review.memberId === memberId;
    if (!isAuthor) thread.append(commentForm(review, null, thread));
    else thread.append(element("small", " You can reply to other members here."));

    // Build each node first so equal timestamps cannot separate a reply from its parent.
    const nodes = new Map();
    for (const c of comments) {
      const box = element("div");
      box.className = "comment";
      nodes.set(c.id, box);
      if (c.isDeleted) {
        box.append(element("small", "[deleted]"));
        continue;
      }
      box.append(element("strong", c.username),
        element("small", " · " + new Date(c.createdAt).toLocaleString()), element("p", c.commentText));
      const own = c.memberId === memberId;
      const editor = element("div");
      if (!isAuthor || !own) {
        box.append(button("Reply", () => {
          if (editor.firstChild) editor.replaceChildren();
          else {
            editor.append(commentForm(review, c.id, thread));
            editor.querySelector("textarea").focus();
          }
        }));
      }
      if (own) box.append(button("Delete", async () => {
        if (!confirm("Delete your comment? Replies will stay visible.")) return;
        try {
          await request("comment/delete", "DELETE", { commentId: c.id });
          await loadThread(review, thread, "Comment deleted.");
        } catch (err) {
          editor.textContent = err.message;
        }
      }));
      box.append(editor);
    }
    for (const c of comments) {
      const parent = c.parentCommentId ? nodes.get(c.parentCommentId) : thread;
      parent.append(nodes.get(c.id));
    }
  } catch (err) {
    thread.textContent = err.message;
  }
}

function filterProducts() {
  const search = document.getElementById("searchInput").value.toLowerCase();
  const category = document.getElementById("categoryFilter").value;
  const sort = document.getElementById("sortFilter").value;

  let filtered = allProducts.filter((p) => {
    const matchSearch =
      (p.name || "").toLowerCase().includes(search) ||
      (p.description && p.description.toLowerCase().includes(search));
    const matchCategory = !category || p.productType === category;
    return matchSearch && matchCategory;
  });

  if (sort === "price-asc") filtered.sort((a, b) => a.unitPrice - b.unitPrice);
  else if (sort === "price-desc") filtered.sort((a, b) => b.unitPrice - a.unitPrice);
  else if (sort === "name-asc") filtered.sort((a, b) => (a.name || "").localeCompare(b.name || ""));

  renderProducts(filtered);
}

function goToReview(productId, productName) {
  localStorage.setItem("selectedProductId", productId);
  localStorage.setItem("selectedProductName", decodeURIComponent(productName));
  window.location.href = "/review/create";
}

function logout() {
  localStorage.clear();
  window.location.href = "/auth/login";
}

function showError(msg) {
  const el = document.getElementById("message");
  el.textContent = msg;
  el.className = "message error";
}
