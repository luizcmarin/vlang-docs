module main

import os

fn clean_output_directory(out string) ! {
	if os.exists(out) {
		os.rmdir_all(out)!
	}
}

fn create_output_directory(out string) ! {
	if !os.exists(out) {
		os.mkdir(out)!
	}
}

fn copy_assets_to_output(out string) ! {
	os.cp_all(os.join_path(template_path, 'assets'), os.join_path(out, 'assets'), true)!
}

fn write_output_file(out string, filename string, content string) ! {
	os.write_file(os.join_path(out, filename), content)!
}
