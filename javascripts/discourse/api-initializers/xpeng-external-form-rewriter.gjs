import { apiInitializer } from "discourse/lib/api";

export default apiInitializer((api) => {
  const interfaceColor = api.container.lookup("service:interface-color");
  const site = api.container.lookup("service:site");

  const domains =
    settings.external_form_domains
      ?.split("|")
      .map((d) => d.trim().toLowerCase())
      .filter(Boolean) || [];

  if (!domains.length) {
    return;
  }

  const isTargetDomain = (hostname) => domains.includes(hostname);

  const getThemeParam = () => {
    if (interfaceColor?.darkModeForced) {
      return "dark";
    }

    if (interfaceColor?.lightModeForced) {
      return "light";
    }

    return window.matchMedia("(prefers-color-scheme: dark)").matches
      ? "dark"
      : "light";
  };

  const getUidParam = () => {
    const user = api.getCurrentUser();
    if (!user) {
      return null;
    }

    const field = site?.user_fields?.find((f) => f.name === settings.uid_field);
    if (!field) {
      return null;
    }

    return user.custom_fields?.[`user_field_${field.id}`] || null;
  };

  const buildUrl = (urlStr) => {
    let url;

    try {
      url = new URL(urlStr, window.location.origin);
    } catch {
      return null;
    }

    if (!isTargetDomain(url.hostname.toLowerCase())) {
      return null;
    }

    url.searchParams.set(settings.theme_param_name, getThemeParam());

    const uid = getUidParam();
    if (uid) {
      url.searchParams.set(settings.uid_param_name, uid);
    } else {
      url.searchParams.delete(settings.uid_param_name);
    }

    return url.toString();
  };

  const rewriteAnchor = (anchor) => {
    if (!anchor?.href) {
      return;
    }

    const rewritten = buildUrl(anchor.href);
    if (!rewritten) {
      return;
    }

    if (anchor.href !== rewritten) {
      anchor.href = rewritten;
      if (new URL(rewritten).origin !== window.location.origin) {
        anchor.target = "_blank";
        anchor.rel = "noopener noreferrer";
      }
    }
  };

  const rewriteAnchorsWithin = (root = document) => {
    root.querySelectorAll?.("a[href]").forEach(rewriteAnchor);
  };

  rewriteAnchorsWithin(document);

  document.addEventListener(
    "mouseenter",
    (event) => {
      const anchor = event.target.closest?.("a[href]");
      if (anchor) {
        rewriteAnchor(anchor);
      }
    },
    true
  );

  document.addEventListener("focusin", (event) => {
    const anchor = event.target.closest?.("a[href]");
    if (anchor) {
      rewriteAnchor(anchor);
    }
  });

  document.addEventListener("contextmenu", (event) => {
    const anchor = event.target.closest?.("a[href]");
    if (anchor) {
      rewriteAnchor(anchor);
    }
  });

  document.addEventListener("click", (event) => {
    const anchor = event.target.closest?.("a[href]");
    if (anchor) {
      rewriteAnchor(anchor);
    }
  });

  const observer = new MutationObserver((mutations) => {
    for (const mutation of mutations) {
      mutation.addedNodes.forEach((node) => {
        if (node.nodeType !== Node.ELEMENT_NODE) {
          return;
        }

        if (node.matches?.("a[href]")) {
          rewriteAnchor(node);
        }

        rewriteAnchorsWithin(node);
      });
    }
  });

  observer.observe(document.body, {
    childList: true,
    subtree: true,
  });
});
