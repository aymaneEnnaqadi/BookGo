package com.bookgo.service.impl;

import java.awt.Color;
import java.awt.Graphics2D;
import java.awt.RenderingHints;
import java.awt.geom.AffineTransform;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.nio.BufferUnderflowException;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;
import java.util.Iterator;
import java.util.Locale;
import java.util.Set;

import com.bookgo.exception.InvalidCoverException;

import javax.imageio.IIOImage;
import javax.imageio.ImageIO;
import javax.imageio.ImageReadParam;
import javax.imageio.ImageReader;
import javax.imageio.ImageWriteParam;
import javax.imageio.ImageWriter;
import javax.imageio.stream.MemoryCacheImageInputStream;
import javax.imageio.stream.MemoryCacheImageOutputStream;

/**
 * Redraws the photos sent by the members. Only the pixels are kept: a phone also writes hidden data in its photos, such
 * as the GPS position of the owner's home.
 */
final class CoverImages {

	static final int MAX_SIDE = 1200;

	private static final long MAX_PIXELS = 25_000_000;

	private static final Set<String> FORMATS = Set.of("jpeg", "png");

	private static final byte[] EXIF = "Exif\0\0".getBytes(StandardCharsets.US_ASCII);

	private static final int ORIENTATION_TAG = 0x0112;

	private CoverImages() {
	}

	/**
	 * Returns the image in JPEG, at most {@value #MAX_SIDE} pixels wide and high. One image at a time, because an opened
	 * image takes far more memory than its file.
	 */
	static synchronized byte[] redraw(byte[] file) {
		try {
			return write(draw(read(file), orientation(file)));
		}
		catch (IOException | RuntimeException ex) { // The readers of Java also throw unchecked exceptions.
			throw new InvalidCoverException();
		}
	}

	private static BufferedImage read(byte[] file) throws IOException {
		try (var input = new MemoryCacheImageInputStream(new ByteArrayInputStream(file))) {
			// Chosen from the content: the name and the type announced by the client prove nothing.
			Iterator<ImageReader> readers = ImageIO.getImageReaders(input);
			if (!readers.hasNext()) {
				throw new IOException("Not an image");
			}
			ImageReader reader = readers.next();
			try {
				if (!FORMATS.contains(reader.getFormatName().toLowerCase(Locale.ROOT))) {
					throw new IOException("Format refused");
				}
				reader.setInput(input, true, true);
				// Read from the header, before the pixels take any memory.
				int width = reader.getWidth(0);
				int height = reader.getHeight(0);
				if ((long) width * height > MAX_PIXELS) {
					throw new IOException("Too many pixels");
				}
				ImageReadParam param = reader.getDefaultReadParam();
				int step = Math.max(1, Math.max(width, height) / (2 * MAX_SIDE));
				param.setSourceSubsampling(Math.min(step, width), Math.min(step, height), 0, 0);
				return reader.read(0, param);
			}
			finally {
				reader.dispose();
			}
		}
	}

	private static BufferedImage draw(BufferedImage source, int orientation) {
		BufferedImage image = source;
		// Halving first keeps the details that one big reduction would lose.
		while (Math.max(image.getWidth(), image.getHeight()) > 2 * MAX_SIDE) {
			image = draw(image, 1, 0.5);
		}
		return draw(image, orientation, Math.min(1, (double) MAX_SIDE / Math.max(image.getWidth(), image.getHeight())));
	}

	private static BufferedImage draw(BufferedImage source, int orientation, double scale) {
		int width = Math.max(1, (int) Math.round(source.getWidth() * scale));
		int height = Math.max(1, (int) Math.round(source.getHeight() * scale));
		boolean isOnItsSide = orientation >= 5;
		BufferedImage target = new BufferedImage(isOnItsSide ? height : width, isOnItsSide ? width : height,
				BufferedImage.TYPE_INT_RGB);
		Graphics2D graphics = target.createGraphics();
		try {
			// Under the transparent parts of a PNG.
			graphics.setColor(Color.WHITE);
			graphics.fillRect(0, 0, target.getWidth(), target.getHeight());
			graphics.setRenderingHint(RenderingHints.KEY_INTERPOLATION, RenderingHints.VALUE_INTERPOLATION_BILINEAR);
			graphics.transform(upright(orientation, width, height));
			graphics.drawImage(source, 0, 0, width, height, null);
		}
		finally {
			graphics.dispose();
		}
		return target;
	}

	/** Puts upright a photo of this size, for each orientation of the EXIF standard. */
	private static AffineTransform upright(int orientation, int width, int height) {
		return switch (orientation) {
			case 2 -> new AffineTransform(-1, 0, 0, 1, width, 0);
			case 3 -> new AffineTransform(-1, 0, 0, -1, width, height);
			case 4 -> new AffineTransform(1, 0, 0, -1, 0, height);
			case 5 -> new AffineTransform(0, 1, 1, 0, 0, 0);
			case 6 -> new AffineTransform(0, 1, -1, 0, height, 0);
			case 7 -> new AffineTransform(0, -1, -1, 0, height, width);
			case 8 -> new AffineTransform(0, -1, 1, 0, 0, width);
			default -> new AffineTransform();
		};
	}

	private static byte[] write(BufferedImage image) throws IOException {
		var bytes = new ByteArrayOutputStream();
		ImageWriter writer = ImageIO.getImageWritersByFormatName("jpeg").next();
		try (var output = new MemoryCacheImageOutputStream(bytes)) {
			ImageWriteParam param = writer.getDefaultWriteParam();
			param.setCompressionMode(ImageWriteParam.MODE_EXPLICIT);
			param.setCompressionQuality(0.85f);
			writer.setOutput(output);
			writer.write(null, new IIOImage(image, null, null), param);
		}
		finally {
			writer.dispose();
		}
		return bytes.toByteArray();
	}

	/** How the phone was held, from 1 (upright) to 8. Java ignores it when it reads a JPEG. */
	private static int orientation(byte[] file) {
		try {
			ByteBuffer jpeg = ByteBuffer.wrap(file);
			if (jpeg.getShort() != (short) 0xFFD8) {
				return 1;
			}
			while (true) {
				int marker = jpeg.getShort() & 0xFFFF;
				int length = (jpeg.getShort() & 0xFFFF) - 2;
				if (marker == 0xFFDA || marker < 0xFF00 || length < 0) { // The pixels start, or the file is damaged.
					return 1;
				}
				ByteBuffer segment = jpeg.slice(jpeg.position(), length);
				if (marker == 0xFFE1 && length > EXIF.length) {
					byte[] header = new byte[EXIF.length];
					segment.get(header);
					if (Arrays.equals(header, EXIF)) {
						return exifOrientation(segment.slice());
					}
				}
				jpeg.position(jpeg.position() + length);
			}
		}
		catch (BufferUnderflowException | IndexOutOfBoundsException | IllegalArgumentException ex) {
			return 1;
		}
	}

	private static int exifOrientation(ByteBuffer tiff) {
		tiff.order((tiff.getShort(0) == 0x4949) ? ByteOrder.LITTLE_ENDIAN : ByteOrder.BIG_ENDIAN);
		int directory = tiff.getInt(4);
		int entries = tiff.getShort(directory) & 0xFFFF;
		for (int i = 0; i < entries; i++) {
			int entry = directory + 2 + i * 12;
			if ((tiff.getShort(entry) & 0xFFFF) == ORIENTATION_TAG) {
				return tiff.getShort(entry + 8);
			}
		}
		return 1;
	}

}
