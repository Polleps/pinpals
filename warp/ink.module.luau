-- All drawing is in the same 1080-line coordinate space as the cabinets.
local M = {}
local k, ox, oy, baseX, baseY
function M.origin(x,y)
    ox,oy = baseX+x*k,baseY+y*k
end
function M.fit(dx,dy)
    local w,h = hud.size()
    k = math.min(h/1080,w/1536)
    baseX,baseY = (w-1920*k)/2+(dx or 0)*k,(h-1080*k)/2+(dy or 0)*k
    M.origin(0,0)
    hud.box(0,0,w,h,"#090916")
end
-- Draw something at a size of its own: `fn` works around (0,0).
function M.scaled(x,y,size,fn,...)
    local a,b,c = k,ox,oy
    ox,oy,k = ox+x*k,oy+y*k,k*size
    fn(0,0,...)
    k,ox,oy = a,b,c
end
function M.box(x,y,w,h,c,r)
    hud.box(ox+x*k,oy+y*k,w*k,h*k,c,(r or 0)*k)
end
function M.dot(x,y,r,c)
    hud.circle(ox+x*k,oy+y*k,r*k,c)
end
function M.text(s,x,y,size,c,w)
    w = w or 300
    hud.text(s,ox+(x-w/2)*k,oy+y*k,{width=w*k,size=size*k,color=c,align="center"})
end
-- Player `id`'s own button, centred on the point. It lights up while held.
function M.button(id,name,x,y,size,held,dim)
    local r = (held and 1.25 or 1)*size
    hud.button(id,name,ox+(x-r/2)*k,oy+(y-r/2)*k,r*k,dim or held and 1 or 0.62)
end
function M.poly(points,c,x,y,sx,sy)
    local p = {}
    local a,b = ox+(x or 0)*k,oy+(y or 0)*k
    local u,v = (sx or 1)*k,(sy or sx or 1)*k
    for i=1,#points,2 do p[i],p[i+1]=a+points[i]*u,b+points[i+1]*v end
    hud.polygon(p,c)
end
function M.line(x,y,u,v,w,c)
    local dx,dy = u-x,v-y
    local len = math.sqrt(dx*dx+dy*dy)
    if len<0.001 then return end
    local a,b = -dy*w/(2*len),dx*w/(2*len)
    M.poly({x+a,y+b,u+a,v+b,u-a,v-b,x-a,y-b},c)
end
function M.path(p,w,c,offset)
    local dy = offset or 0
    for i=1,#p-2,2 do
        M.line(p[i],p[i+1]+dy,p[i+2],p[i+3]+dy,w,c)
        if w>=4 then M.dot(p[i],p[i+1]+dy,w/2,c) end
    end
    if w>=4 then M.dot(p[#p-1],p[#p]+dy,w/2,c) end
end
function M.star(x,y,r,c)
    M.poly({0,-1,0.2,-0.23,0.78,0,0.2,0.23,0,1,-0.2,0.23,-0.78,0,-0.2,-0.23},c,x,y,r)
end
function M.halo(x,y,r,c)
    for i=1,5 do M.dot(x,y,r*(1.2-0.2*i),c.."16") end
end
function M.ring(x,y,r,w,c,n,step)
    n,step = n or 32,step or 1
    for i=1,n do
        local a,b = i*6.283185/n,(i+step)*6.283185/n
        M.line(x+r*math.sin(a),y-r*math.cos(a),x+r*math.sin(b),y-r*math.cos(b),w,c)
    end
end
function M.flame(x,y,r,t)
    local wind = 0.18*math.sin(t*7+x)
    M.halo(x,y-r*0.4,2*r,"#ff551f")
    M.poly({0,0,-0.44,-0.25,-0.6,-0.9,-0.29,-0.68,wind,-2,0.52,-0.8,0.45,-0.3},"#ff6428",x,y,r)
    M.poly({0,0,-0.29,-0.3,0,-1.23,0.28,-0.4},"#fff7a4",x,y,r)
end
return M
