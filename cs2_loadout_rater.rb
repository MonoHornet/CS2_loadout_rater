require "sinatra"
require "fileutils"
require "json"
set :public_folder, __dir__
require "chunky_png"

def average_color(image,x_start,y_start,x_end,y_end)
    reds = []
    greens = []
    blues = []
    y = y_start
    while y <= y_end
        x = x_start
        while x <= x_end
            pixel = image[x,y]
            r = ChunkyPNG::Color.r(pixel)
            g = ChunkyPNG::Color.g(pixel)
            b = ChunkyPNG::Color.b(pixel)
            reds << r
            greens << g
            blues << b
            x += 1
        end
        y += 1
    end
    avg_r = reds.sum / reds.length
    avg_g = greens.sum / greens.length
    avg_b = blues.sum / blues.length
    return avg_r, avg_g, avg_b
end

def RGB_to_HSV(avg_r, avg_g, avg_b)
    r1 = avg_r/255.0
    g1 = avg_g/255.0
    b1 = avg_b/255.0
    cmax = [r1,g1,b1].max
    cmin = [r1,g1,b1].min
    delta = cmax-cmin
    #calculating hue
    if cmax == r1
        h = 60 * (((g1-b1)/delta) %6)
    elsif cmax == g1
        h = 60 * (((b1-r1)/delta) +2)
    else
        h = 60 * (((r1-g1)/delta) + 4)
    end
    #calculating saturation
    if cmax == 0
        s = 0
    else
        s = delta/cmax
    end
    #calculating value
    v = cmax
    return h,s,v


end

def loadout_rating(h1,h2)
    color_match = ""
    score = 0
    h_diff = (h1-h2).abs
    h_diff = 360-h_diff if h_diff > 180
   complementary_score = 10 - ((h_diff-180).abs / 18.0)
   triadic_score = 10 - ([(h_diff-120).abs, (h_diff-240).abs].min / 12.0)
   analogous_score = 10 - (h_diff / 3.0).abs
   score = [complementary_score,triadic_score,analogous_score, 0].max.round(1)
   if score == complementary_score.round(1)
    color_match = "Complementary"
   elsif score == triadic_score.round(1)
    color_match = "Triadic"
   elsif score == analogous_score.round(1)
    color_match = "Analogous"
   else
    color_match = "No Correlation"
   end
   return score,color_match
end

get "/" do
  erb :index
end

post "/upload" do
  file = params[:image]
  @filename = file[:filename]
  tempfile = file[:tempfile]
  FileUtils.cp(tempfile.path, "img/#{@filename}")
  erb :index
end

post "/rate" do
  data = JSON.parse(request.body.read)
  #puts data
  image = ChunkyPNG::Image.from_file("img/#{data["filename"]}")


  avg_r1,avg_g1,avg_b1 = average_color(image, data["box1"]["x1"],data["box1"]["y1"],data["box1"]["x2"],data["box1"]["y2"])
  h1,s1,v1 = RGB_to_HSV(avg_r1,avg_g1,avg_b1)

  avg_r2,avg_g2,avg_b2 = average_color(image, data["box2"]["x1"],data["box2"]["y1"],data["box2"]["x2"],data["box2"]["y2"])
  h2,s2,v2 = RGB_to_HSV(avg_r2,avg_g2,avg_b2)

  score, color_match = loadout_rating(h1,h2)
  "#{score} - #{color_match}"
end

