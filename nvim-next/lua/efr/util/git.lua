local M = {}

local function git(args, cwd)
	local out = vim.system(vim.list_extend({ "git" }, args), { cwd = cwd, text = true }):wait()
	return out.code == 0 and vim.trim(out.stdout) or nil
end

--- The branch work is compared against: origin's default branch, else main or master.
---@param cwd? string
---@return string?
function M.default_branch(cwd)
	local head = git({ "symbolic-ref", "--short", "refs/remotes/origin/HEAD" }, cwd)
	if head then
		return head
	end
	for _, ref in ipairs({ "origin/main", "origin/master", "main", "master" }) do
		if git({ "rev-parse", "--verify", "--quiet", ref }, cwd) then
			return ref
		end
	end
end

--- Where HEAD left the default branch: everything since is this branch's work.
---@param cwd? string
---@return { ref: string, sha: string }?
function M.merge_base(cwd)
	local ref = M.default_branch(cwd)
	local sha = ref and git({ "merge-base", "HEAD", ref }, cwd)
	return sha and { ref = ref, sha = sha } or nil
end

return M
