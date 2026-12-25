-- Preserve key associations and metadata whenever a standard DataStore entry is rewritten.
return function(store, key, transform)
 return store:UpdateAsync(key, function(current, keyInfo)
  local updated = transform(current)
  if updated == nil then return nil end
  if keyInfo == nil then return updated end
  return updated, keyInfo:GetUserIds(), keyInfo:GetMetadata()
 end)
end
