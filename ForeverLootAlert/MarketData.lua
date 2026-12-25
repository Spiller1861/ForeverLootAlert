local _, F = ...
function F.ValidateMarketQuote(copper, age)
 if type(copper) ~= "number" or copper <= 0 or copper % 1 ~= 0
    or type(age) ~= "number" or age ~= age or age < 0 or age > 7 then return nil end
 return {copper=copper,age=age,source="Auctionator"}
end
function F.GetAuctionPriceAPI()
 local api = Auctionator and Auctionator.API and Auctionator.API.v1
 if api and type(api.GetAuctionPriceByItemLink) == "function"
    and type(api.GetAuctionAgeByItemLink) == "function" then return api end
end
function F.GetMarketPrice(item)
 local api = F.GetAuctionPriceAPI()
 if not api then return nil end
 local link=item.link or (item.id and ('item:'..item.id))
 if not link then return nil end
 local copper = F.Call(api.GetAuctionPriceByItemLink, "ForeverLootAlert", link)
 local age = F.Call(api.GetAuctionAgeByItemLink, "ForeverLootAlert", link)
 return F.ValidateMarketQuote(copper, age)
end
