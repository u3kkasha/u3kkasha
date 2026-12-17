{
  config,
  ...
}:

let
  agentInstructions = ''
    # System

    This is ${if config.internal.wsl.enable then "NixOS (WSL)" else "NixOS"}.

    - Host: `${config.internal.hostName}`

    If a required CLI tool is unavailable, obtain it by prefixing the command with Nix Comma (`,`).

    For example, run `, cowsay 'Nix Comma works!'` to use the `cowsay` CLI from nixpkgs for one command without adding it to the system configuration.

    DuckDB is installed as a system CLI for interactive SQL and local analytical queries.

    For structural code search with ast-grep, follow the [ast-grep MCP rule-writing guide](https://github.com/ast-grep/ast-grep-mcp/blob/main/ast-grep.mdc).

    # Python Scripts

    Use `uv` with PEP 723 for Python scripts. Declare script dependencies in the
    PEP 723 metadata block; for example, use `polars` there when a script needs
    DataFrame processing:

    ```python
    # /// script
    # dependencies = ["polars"]
    # ///

    import polars as pl
    ```

    # Git Commits

    Commit work frequently at appropriate milestones. Keep each commit focused, atomic, and
    independently reviewable. Commit messages MUST use Conventional
    Commits format. Use a concise subject stating what changed and a body explaining why it
    changed and mentioning important implications. The subject and body MUST each be one
    sentence.

    Example:

    ```text
    feat(home): enable shell history synchronization

    Synchronize shell history across sessions so commands remain available after switching terminals.
    ```

    # Snip - CLI Token Optimizer

    When executing shell commands, always prefix them with the Snip proxy to reduce token
    usage.

    ## Usage

    Instead of running commands directly:

    ```text
    git status
    go test ./...
    nix flake check
    nh os switch .
    ```

    Prefix them with Snip:

    ```text
    snip -- git status
    snip -- go test ./...
    ```

    This applies to all shell commands. Snip filters verbose output while preserving errors
    and essential information. You can bypass the Snip proxy and run a command directly when
    you want to see its unfiltered output.

    <!-- CODEGRAPH_START -->

    ## CodeGraph

    In repositories indexed by CodeGraph (a `.codegraph/` directory exists at the repository
    root), use it before text search or reading files when locating or understanding code:

    - Use the `codegraph_explore` MCP tool when available. It returns relevant symbols with
      verbatim source and call paths, including dynamic-dispatch relationships that text
      search cannot follow. Name a file or symbol in the query to read its current
      line-numbered source.
    - The shell fallback is `codegraph explore "<symbol names or question>"`.

    If there is no `.codegraph/` directory, skip CodeGraph; indexing is the user's decision.
    <!-- CODEGRAPH_END -->
  '';
in
{
  programs.codex.context = agentInstructions;
  programs.opencode.context = agentInstructions;
}
