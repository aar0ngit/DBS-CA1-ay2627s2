const byId = id => document.getElementById(id);
const fields = ["startDate", "endDate", "productCategory", "genderFilter", "statusFilter",
  "ageGroup", "groupBy", "sortBy", "minTotal"];
const detail = {
  orderId: "Order ID", latestDate: "Order date", customer: "Customer", gender: "Gender",
  productName: "Product", category: "Category", quantity: "Qty", unitPrice: "Unit price (S$)",
  amount: "Value (S$)", status: "Status"
};
let requestId = 0;

function logout() {
  localStorage.clear();
  location.href = "/auth/login/";
}

function toggleGroups() {
  const single = byId("groupBy").value === "detail";
  byId("minTotal").disabled = single;
  byId("sortBy").querySelector('[value="orders"]').disabled = single;
  if (single) {
    byId("minTotal").value = "";
    if (byId("sortBy").value === "orders") byId("sortBy").value = "latest";
  }
}

function resetFilters() {
  for (const id of fields) {
    const field = byId(id);
    if (field.tagName === "SELECT") field.selectedIndex = 0;
    else field.value = "";
  }
  toggleGroups();
  loadSummary();
}

function message(text, type) {
  byId("message").textContent = text;
  byId("message").className = text ? "message " + type : "message hidden";
}

function updateStatCards(totals) {
  byId("statTotalOrders").textContent = totals?.orderCount ?? "0";
  byId("statTotalRevenue").textContent = "S$" + Number(totals?.amount ?? 0).toFixed(2);
  byId("statTotalCustomers").textContent = totals?.customerCount ?? "0";
  byId("statAvgOrder").textContent = totals ? "S$" + Number(totals.averageOrder).toFixed(2) : "N/A";
}

function renderTable(rows, group, label) {
  const columns = group === "detail" ? detail : {
    groupName: label, latestDate: "Latest order", orderCount: "Orders",
    customerCount: "Customers", quantity: "Qty", amount: "Value (S$)", averageOrder: "Avg/order (S$)"
  };
  const table = byId("summaryTable");
  const head = table.tHead.rows[0];
  head.replaceChildren();
  for (const name of Object.values(columns)) {
    const th = document.createElement("th");
    th.textContent = name;
    head.append(th);
  }
  const body = table.tBodies[0];
  body.replaceChildren();
  for (const row of rows) {
    const tr = body.insertRow();
    for (const key of Object.keys(columns)) {
      let value = row[key];
      if (key === "latestDate") value = new Date(value).toLocaleString("en-SG");
      if (["unitPrice", "amount", "averageOrder"].includes(key)) value = Number(value).toFixed(2);
      tr.insertCell().textContent = value ?? "Unspecified";
    }
  }
  byId("resultCount").textContent = rows.length + " rows";
  document.querySelector(".btn-export").disabled = !rows.length;
}

async function loadSummary() {
  const id = ++requestId;
  const params = new URLSearchParams();
  for (const name of fields) params.set(name, byId(name).value);
  const label = byId("groupBy").selectedOptions[0].textContent;
  renderTable([], params.get("groupBy"), label);
  document.querySelectorAll(".stat-value").forEach(node => node.textContent = "...");
  message("Loading orders...", "info");
  try {
    const res = await fetch("/api/admin/summary?" + params, {
      headers: { Authorization: "Bearer " + localStorage.getItem("token") }
    });
    if (id !== requestId) return;
    if (res.status === 401 || res.status === 403) return logout();
    const data = await res.json();
    if (id !== requestId) return;
    if (!res.ok) throw new Error(data.message);
    updateStatCards(data.totals);
    renderTable(data.rows, params.get("groupBy"), label);
    message(data.rows.length ? "" : "No rows match these filters or minimum total.", "info");
  } catch (err) {
    if (id !== requestId) return;
    document.querySelectorAll(".stat-value").forEach(node => node.textContent = "N/A");
    message(err.message, "error");
  }
}

function exportCSV() {
  const rows = Array.from(byId("summaryTable").rows);
  if (rows.length < 2) return;
  const csv = rows.map(row => Array.from(row.cells, cell => {
    let value = cell.textContent;
    if (/^\s*[=+@-]/.test(value)) value = "'" + value;
    return '"' + value.replaceAll('"', '""') + '"';
  }).join(",")).join("\r\n");
  const link = document.createElement("a");
  link.href = URL.createObjectURL(new Blob([csv], { type: "text/csv;charset=utf-8" }));
  link.download = "sales-orders.csv";
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 1000);
}

if (!localStorage.getItem("token")) logout();
else if (localStorage.getItem("role") !== "1") location.replace("/product/retrieve/");
else {
  byId("navUsername").textContent = localStorage.getItem("username");
  byId("groupBy").onchange = toggleGroups;
  resetFilters();
}
