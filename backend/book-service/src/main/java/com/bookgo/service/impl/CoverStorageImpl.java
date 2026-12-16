package com.bookgo.service.impl;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.UUID;

import com.bookgo.service.ICoverStorage;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Service;

/** Stores the covers in a folder, which is a Docker volume. */
@Service
public class CoverStorageImpl implements ICoverStorage {

	private static final Logger log = LoggerFactory.getLogger(CoverStorageImpl.class);

	private final Path folder;

	public CoverStorageImpl(@Value("${bookgo.covers.folder}") Path folder) throws IOException {
		this.folder = Files.createDirectories(folder);
	}

	@Override
	public String store(byte[] image) {
		byte[] cover = CoverImages.redraw(image);
		String name = UUID.randomUUID() + ".jpg";
		try {
			Files.write(this.folder.resolve(name), cover);
		}
		catch (IOException ex) {
			delete(name);
			throw new UncheckedIOException(ex);
		}
		return name;
	}

	@Override
	public Resource load(String name) {
		return new FileSystemResource(this.folder.resolve(name));
	}

	/** A file that cannot be deleted only takes space, so the operation continues. */
	@Override
	public void delete(String name) {
		try {
			Files.deleteIfExists(this.folder.resolve(name));
		}
		catch (IOException ex) {
			log.warn("Cover {} not deleted", name, ex);
		}
	}

}
