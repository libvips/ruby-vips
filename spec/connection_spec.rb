require "spec_helper"

RSpec.describe Vips::Source, version: [8, 9] do
  it "can create a source from a descriptor" do
    source = Vips::Source.new_from_descriptor(0)

    expect(source)
  end

  it "can create a source from a filename" do
    source = Vips::Source.new_from_file simg("wagon.jpg")

    expect(source)
  end

  it "can't create a source from a bad filename" do
    expect {
      Vips::Source.new_from_file simg("banana.jpg")
    }.to raise_exception(Vips::Error)
  end

  it "can create a source from an area of memory" do
    str = File.binread(simg("wagon.jpg"))
    source = Vips::Source.new_from_memory str

    expect(source)
  end

  it "sources have filenames and nicks" do
    source = Vips::Source.new_from_file simg("wagon.jpg")

    expect(source.filename).to eq(simg("wagon.jpg"))
    expect(source.nick)
  end

  it "can load an image from filename source" do
    source = Vips::Source.new_from_file simg("wagon.jpg")
    image = Vips::Image.new_from_source source, ""
    real = Vips::Image.new_from_file simg("wagon.jpg")

    expect(image)
    expect(image.width).to eq(real.width)
    expect(image.height).to eq(real.height)
    expect(image.bands).to eq(real.bands)
    expect(image.avg).to eq(real.avg)
  end
end

RSpec.describe Vips::Target, version: [8, 9] do
  it "can create a target to a filename" do
    target = Vips::Target.new_to_file timg("x.jpg")

    expect(target)
  end

  it "can create a target to a descriptor" do
    target = Vips::Target.new_to_descriptor 1

    expect(target)
  end

  it "can create a target to a memory area" do
    target = Vips::Target.new_to_memory

    expect(target)
  end

  it "can't create a target to a bad filename" do
    expect {
      target = Vips::Target.new_to_file "/banana/monkey"
      image = Vips::Image.black 1, 1
      image.write_to_target(target, "")
    }.to raise_exception(Vips::Error)
  end

  it "can save an image to a filename target" do
    source = Vips::Source.new_from_file simg("wagon.jpg")
    image = Vips::Image.new_from_source source, ""
    filename = timg("x4.png")
    target = Vips::Target.new_to_file filename
    image.write_to_target target, ".png"
    real = Vips::Image.new_from_file simg("wagon.jpg")

    image = Vips::Image.new_from_file filename
    expect(image)
    expect(image.width).to eq(real.width)
    expect(image.height).to eq(real.height)
    expect(image.bands).to eq(real.bands)
    expect(image.avg).to eq(real.avg)
  end

  it "can save an image to a memory target" do
    source = Vips::Source.new_from_file simg("wagon.jpg")
    image = Vips::Image.new_from_source source, ""
    target = Vips::Target.new_to_memory
    image.write_to_target target, ".png"
    memory = target.get("blob")

    image = Vips::Image.new_from_buffer memory, ""
    expect(image)
    expect(image.width).to eq(685)
    expect(image.height).to eq(478)
    expect(image.bands).to eq(3)
    expect(image.avg).to be_within(0.001).of(109.789)
  end
end

RSpec.describe Vips::SourceCustom, version: [8, 9] do
  it "can create a custom source" do
    source = Vips::SourceCustom.new

    expect(source)
  end

  it "can load a custom source" do
    file = File.open simg("wagon.jpg"), "rb"
    source = Vips::SourceCustom.new
    source.on_read { |length| file.read length }
    source.on_seek do |offset, whence|
      file.seek(offset, whence)
      file.tell
    end
    image = Vips::Image.new_from_source source, ""
    real = Vips::Image.new_from_file simg("wagon.jpg")

    expect(image)
    expect(image.width).to eq(real.width)
    expect(image.height).to eq(real.height)
    expect(image.bands).to eq(real.bands)
    expect(image.avg).to eq(real.avg)
  end

  it "doesn't print anything when on_read reaches the end" do
    file = File.open simg("alpha.png"), "rb"
    source = Vips::SourceCustom.new
    source.on_read { |length| file.read length }

    expect {
      image = Vips::Image.new_from_source source, ""
      image.avg
    }.not_to output.to_stdout
  end

  it "on_seek is optional" do
    file = File.open simg("wagon.jpg"), "rb"
    source = Vips::SourceCustom.new
    source.on_read { |length| file.read length }
    image = Vips::Image.new_from_source source, ""
    real = Vips::Image.new_from_file simg("wagon.jpg")

    expect(image)
    expect(image.width).to eq(real.width)
    expect(image.height).to eq(real.height)
    expect(image.bands).to eq(real.bands)
    expect(image.avg).to eq(real.avg)
  end

  it "can create a custom target" do
    target = Vips::TargetCustom.new

    expect(target)
  end
end

RSpec.describe Vips::TargetCustom, version: [8, 14] do
  # libvips before 8.14 had a broken on_end, so close ourselves
  it "can write an image to a custom target with explicit close" do
    filename = timg("x5.png")
    file = File.open filename, "wb"
    target = Vips::TargetCustom.new
    target.on_write { |chunk| file.write(chunk) }

    image = Vips::Image.new_from_file simg("wagon.jpg")
    image.write_to_target target, ".png"
    file.close

    image = Vips::Image.new_from_file filename
    real = Vips::Image.new_from_file simg("wagon.jpg")
    expect(image)
    expect(image.width).to eq(real.width)
    expect(image.height).to eq(real.height)
    expect(image.bands).to eq(real.bands)
    expect(image.avg).to eq(real.avg)
  end

  it "can write an image to a custom target" do
    filename = timg("x5.png")
    file = File.open filename, "wb"
    target = Vips::TargetCustom.new
    target.on_write { |chunk| file.write(chunk) }
    target.on_end do
      file.close
      0
    end

    image = Vips::Image.new_from_file simg("wagon.jpg")
    image.write_to_target target, ".png"

    image = Vips::Image.new_from_file filename
    real = Vips::Image.new_from_file simg("wagon.jpg")
    expect(image)
    expect(image.width).to eq(real.width)
    expect(image.height).to eq(real.height)
    expect(image.bands).to eq(real.bands)
    expect(image.avg).to eq(real.avg)
  end

  it "can write to a custom target as TIFF" do
    filename = timg("x6.tif")
    file = File.open filename, "w+b"
    target = Vips::TargetCustom.new
    target.on_write { |chunk| file.write(chunk) }
    target.on_read { |length| file.read length }
    target.on_seek do |offset, whence|
      file.seek(offset, whence)
      file.tell
    end
    target.on_end do
      file.close
      0
    end

    image = Vips::Image.new_from_file simg("wagon.jpg")
    image.write_to_target target, ".tif"

    image = Vips::Image.new_from_file filename
    real = Vips::Image.new_from_file simg("wagon.jpg")
    expect(image)
    expect(image.width).to eq(real.width)
    expect(image.height).to eq(real.height)
    expect(image.bands).to eq(real.bands)
    expect(image.avg).to eq(real.avg)
  end
end
