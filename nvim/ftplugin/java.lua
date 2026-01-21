-- Custom: lua file to specifically run java files
-- uses jdtls and nvim-jdtls
--
-- More notes not javadev
-- jdtls requires java21 to run the language server, but it can be configed to suggest syntax from lower versions of java given the pom or build.gradle.
-- If you get issues with the syntax try clearing out the cache .local/share/nvim/jdtls-workspaces/app  the client might have cache a verions as you modify the version in the build files
-- Please please please get your root identifier correct when starting nvim. If you don't you are gonna have issues injecting lombok and other syntax modifiers.
--
-- More:
-- :h ftplugin -> basically this is a space for global plugins. Mostly for lanugaes that need perproject loading over per buffer setup.

-- Hard set locations.
local jdtls = require("jdtls")
local java_bin = vim.fn.expand("~/Library/Java/JavaVirtualMachines/jdk-21.0.2.jdk/Contents/Home/bin/java")
local jdtls_root = vim.fn.expand("~/.local/share/nvim/mason/packages/jdtls")
local lombok_jar = jdtls_root .. "/lombok.jar"
local launcher_jar = vim.fn.glob(jdtls_root .. "/plugins/org.eclipse.equinox.launcher_*.jar")
local is_arm = vim.loop.os_uname().machine:match("arm") ~= nil
local config_dir = jdtls_root .. (is_arm and "/config_mac_arm" or "/config_mac")

local root_dir = require("jdtls.setup").find_root({ "settings.gradle", "settings.gradle.kts", ".git" })
if not root_dir then
  root_dir = require("jdtls.setup").find_root({
    "gradlew",
    "mvnw",
    "pom.xml",
    "build.gradle",
    "build.gradle.kts",
  })
end
if not root_dir then
  return
end

local project_name = vim.fn.fnamemodify(root_dir, ":p:h:t")
local workspace_dir = vim.fn.stdpath("data") .. "/jdtls-workspaces/" .. project_name

local config = {
  cmd = {
    java_bin,
    -- JDTLS bootstrap + logging
    "-Declipse.application=org.eclipse.jdt.ls.core.id1",
    "-Dosgi.bundles.defaultStartLevel=4",
    "-Declipse.product=org.eclipse.jdt.ls.core.product",
    "-Dlog.protocol=true",
    "-Dlog.level=ALL",
    "-Xmx1g",
    -- JDTLS module opens
    "--add-modules=ALL-SYSTEM",
    "--add-opens",
    "java.base/java.util=ALL-UNNAMED",
    "--add-opens",
    "java.base/java.lang=ALL-UNNAMED",
    -- Lombok agent + classpath injection
    "-javaagent:" .. lombok_jar,
    "-Xbootclasspath/a:" .. lombok_jar,
    "-jar",
    launcher_jar,
    "-configuration",
    config_dir,
    "-data",
    workspace_dir,
  },
  root_dir = root_dir,
  settings = {
    java = {
      configuration = {
        annotationProcessing = {
          enabled = true,
        },
      },
    },
  },
}

jdtls.start_or_attach(config)
