const express = require("express");

const app = express();

app.get("/ref", (req, res) => {
  const code = req.query.code;

  const androidLink =
  "https://play.google.com/store/apps/details?id=com.shopfinders.app&referrer=ref=" + code;

  const iosLink =
  "https://apps.apple.com/app/id1234567890";

  const agent = req.headers["user-agent"];

  if (/android/i.test(agent)) {
    res.redirect(androidLink);
  } else if (/iphone|ipad|ipod/i.test(agent)) {
    res.redirect(iosLink);
  } else {
    res.redirect("https://shopfinders.in");
  }
});

app.listen(3000, () => {
  console.log("Server running on port 3000");
});
