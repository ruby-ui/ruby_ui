<!-- Prefix your title above in brackets with one of
("Bug Fix", "Feature", "Documentation", "Maintenance", "Hotfix", "Improvement")
E.g. [Feature] -->

## Related issue
<!-- Include a GitHub issue number issue link. -->
<!-- If there is no issue being resolved, please consider opening one before creating this pull request. -->
Related to #[issue number]


## Description
<!-- Concisely describe what the pull request does, explaining the decision(s) you made if necessary. -->


## Component checklist
<!-- Delete this section if the PR doesn't change a component under gem/lib/ruby_ui/. -->
- [ ] This PR changes a single component. A fix for several components goes in one PR per component.
- [ ] I ran `/shadcn-audit <PR number>` (or followed `.claude/skills/shadcn-audit/SKILL.md`) and its checklist is posted on this PR.
- [ ] Images follow the skill's "Before/after images and video for a fix PR" format: RubyUI on `main`, RubyUI on this PR, and shadcn (Base UI + vega), side by side. A new component has no `main` column.
- [ ] If the change affects how the component is used, `docs/app/views/docs/<component>.rb` is updated.


## Testing instructions
<!-- Give steps for the reviewer to verify that this PR fixes the problem or the feature works as expected. -->
<!-- Consider alternatives to the happy path. -->
